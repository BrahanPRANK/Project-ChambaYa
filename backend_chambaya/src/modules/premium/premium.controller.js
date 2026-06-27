const prisma = require("../../config/prisma");
const env = require("../../config/env");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const {
  createPremiumCheckoutSession,
  constructWebhookEvent,
  retrieveCheckoutSession,
} = require("../../services/stripe.service");
const { sendPremiumActivatedEmail } = require("../../services/email.service");
const { createNotification } = require("../../services/notification.service");

const createPaymentIntentPlaceholder = asyncHandler(async (req, res) => {
  if (!req.user.mainProfessionId) {
    throw new ApiError(403, "Premium is only available for providers");
  }

  if (req.user.isPremium && req.user.premiumExpiresAt && req.user.premiumExpiresAt > new Date()) {
    throw new ApiError(409, "Your premium is already active");
  }

  const verificationRequest = await prisma.profileVerificationRequest.findFirst({
    where: { userId: req.user.id, status: "APPROVED" },
  });

  if (!verificationRequest) {
    throw new ApiError(403, "Profile verification must be approved before premium checkout");
  }

  const amount = Number(req.body.amount || 8);

  const payment = await prisma.payment.create({
    data: {
      userId: req.user.id,
      amount,
      currency: req.body.currency || "PEN",
      status: "PENDING",
    },
  });

  const session = await createPremiumCheckoutSession({
    user: req.user,
    paymentId: payment.id,
    amount,
  });

  const updatedPayment = await prisma.payment.update({
    where: { id: payment.id },
    data: {
      stripeCheckoutSessionId: session.id,
    },
  });

  res.status(201).json({
    data: {
      payment: updatedPayment,
      checkoutUrl: session.url,
      checkoutSessionId: session.id,
    },
  });
});

const activatePremiumForUser = async ({ userId, paymentId, actorUserId, app }) => {
  const user = await prisma.user.findUnique({ where: { id: userId } });

  if (!user) throw new ApiError(404, "User not found");
  if (!user.mainProfessionId) throw new ApiError(400, "User is not a provider");

  if (paymentId) {
    const existingEntitlement = await prisma.premiumEntitlement.findFirst({
      where: { paymentId },
      orderBy: { createdAt: "desc" },
    });

    if (existingEntitlement) return existingEntitlement;
  }

  const now = new Date();
  const currentPremiumUntil =
    user.isPremium && user.premiumExpiresAt && user.premiumExpiresAt > now
      ? user.premiumExpiresAt
      : null;
  const startsAt = currentPremiumUntil || now;
  const endsAt = new Date(startsAt.getTime() + 30 * 24 * 60 * 60 * 1000);

  const result = await prisma.$transaction(async (tx) => {
    const entitlement = await tx.premiumEntitlement.create({
      data: {
        userId: user.id,
        status: "ACTIVE",
        startsAt,
        endsAt,
        paymentId,
        activatedById: actorUserId,
      },
    });

    await tx.user.update({
      where: { id: user.id },
      data: {
        isPremium: true,
        premiumExpiresAt: endsAt,
      },
    });

    if (paymentId) {
      await tx.payment.updateMany({
        where: { id: paymentId },
        data: { status: "PAID", paidAt: new Date() },
      });
    }

    await tx.auditLog.create({
      data: {
        actorUserId,
        action: "activate_premium",
        targetType: "user",
        targetId: user.id,
        metadata: { endsAt, paymentId },
      },
    });

    return entitlement;
  });

  await createNotification(app, {
    userId: user.id,
    type: "PREMIUM_ACTIVATED",
    title: "Premium activado",
    body: "Tu premium de ChambaYa ya está activo.",
    relatedEntityType: "premium",
    relatedEntityId: result.id,
  });

  sendPremiumActivatedEmail(user, endsAt).catch((error) =>
    console.warn("[email] premium failed", error.message)
  );

  return result;
};

const activateManually = asyncHandler(async (req, res) => {
  const result = await activatePremiumForUser({
    userId: req.body.userId,
    paymentId: req.body.paymentId,
    actorUserId: req.user.id,
    app: req.app,
  });

  res.status(201).json({ data: result });
});

const stripeWebhook = asyncHandler(async (req, res) => {
  const signature = req.headers["stripe-signature"];
  const event = constructWebhookEvent(req.body, signature);

  if (event.type === "checkout.session.completed") {
    const session = event.data.object;
    const paymentId = session.metadata?.paymentId;
    const userId = session.metadata?.userId;

    if (paymentId && userId) {
      await prisma.payment.updateMany({
        where: { id: paymentId },
        data: {
          status: "PAID",
          stripePaymentIntentId:
            typeof session.payment_intent === "string" ? session.payment_intent : undefined,
          paidAt: new Date(),
        },
      });

      await activatePremiumForUser({
        userId,
        paymentId,
        actorUserId: null,
        app: req.app,
      });
    }
  }

  if (event.type === "checkout.session.expired") {
    const session = event.data.object;
    const paymentId = session.metadata?.paymentId;

    if (paymentId) {
      await prisma.payment.updateMany({
        where: { id: paymentId },
        data: { status: "FAILED" },
      });
    }
  }

  if (event.type === "charge.refunded" || event.type === "charge.refund.updated") {
    const charge = event.data.object;
    const paymentIntentId = typeof charge.payment_intent === "string" ? charge.payment_intent : null;

    if (paymentIntentId) {
      await prisma.payment.updateMany({
        where: { stripePaymentIntentId: paymentIntentId },
        data: { status: "REFUNDED" },
      });
    }
  }

  res.json({ received: true });
});

const activatePaidCheckoutSession = async ({ sessionId, app }) => {
  const session = await retrieveCheckoutSession(sessionId);

  if (session.payment_status !== "paid") {
    throw new ApiError(400, "Stripe checkout session is not paid yet");
  }

  const paymentId = session.metadata?.paymentId;
  const userId = session.metadata?.userId;

  if (!paymentId || !userId) {
    throw new ApiError(400, "Stripe checkout session metadata is incomplete");
  }

  await prisma.payment.updateMany({
    where: { id: paymentId },
    data: {
      status: "PAID",
      stripePaymentIntentId:
        typeof session.payment_intent === "string" ? session.payment_intent : undefined,
      paidAt: new Date(),
    },
  });

  return activatePremiumForUser({
    userId,
    paymentId,
    actorUserId: null,
    app,
  });
};

const stripeSuccess = asyncHandler(async (req, res) => {
  const { session_id } = req.query;

  if (session_id) {
    await activatePaidCheckoutSession({ sessionId: session_id, app: req.app });
  }

  res.redirect(`${env.frontendUrl}/premium/success`);
});

const stripeCancel = asyncHandler(async (req, res) => {
  res.redirect(`${env.frontendUrl}/premium/cancel`);
});

const myPremium = asyncHandler(async (req, res) => {
  const history = await prisma.premiumEntitlement.findMany({
    where: { userId: req.user.id },
    orderBy: { createdAt: "desc" },
  });

  res.json({
    data: {
      isPremium: req.user.isPremium,
      premiumExpiresAt: req.user.premiumExpiresAt,
      history,
    },
  });
});

const syncMyPremium = asyncHandler(async (req, res) => {
  const pendingPayments = await prisma.payment.findMany({
    where: {
      userId: req.user.id,
      status: "PENDING",
      stripeCheckoutSessionId: { not: null },
    },
    orderBy: { createdAt: "desc" },
    take: 5,
  });

  for (const payment of pendingPayments) {
    try {
      await activatePaidCheckoutSession({
        sessionId: payment.stripeCheckoutSessionId,
        app: req.app,
      });
    } catch (error) {
      if (error.statusCode !== 400) throw error;
    }
  }

  const freshUser = await prisma.user.findUnique({ where: { id: req.user.id } });
  const history = await prisma.premiumEntitlement.findMany({
    where: { userId: req.user.id },
    orderBy: { createdAt: "desc" },
  });

  res.json({
    data: {
      isPremium: freshUser.isPremium,
      premiumExpiresAt: freshUser.premiumExpiresAt,
      history,
    },
  });
});

module.exports = {
  createPaymentIntentPlaceholder,
  activateManually,
  stripeWebhook,
  stripeSuccess,
  stripeCancel,
  myPremium,
  syncMyPremium,
};
