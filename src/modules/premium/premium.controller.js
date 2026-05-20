const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");

const createPaymentIntentPlaceholder = asyncHandler(async (req, res) => {
  if (!req.user.mainProfessionId) {
    throw new ApiError(403, "Premium is only available for providers");
  }

  const payment = await prisma.payment.create({
    data: {
      userId: req.user.id,
      amount: Number(req.body.amount || 0),
      currency: req.body.currency || "PEN",
      status: "PENDING",
      stripePaymentIntentId: req.body.stripePaymentIntentId,
      stripeCheckoutSessionId: req.body.stripeCheckoutSessionId,
    },
  });

  res.status(201).json({ data: payment });
});

const activateManually = asyncHandler(async (req, res) => {
  const user = await prisma.user.findUnique({ where: { id: req.body.userId } });

  if (!user) throw new ApiError(404, "User not found");
  if (!user.mainProfessionId) throw new ApiError(400, "User is not a provider");

  const startsAt = new Date();
  const endsAt = new Date(startsAt.getTime() + 30 * 24 * 60 * 60 * 1000);

  const result = await prisma.$transaction(async (tx) => {
    const entitlement = await tx.premiumEntitlement.create({
      data: {
        userId: user.id,
        status: "ACTIVE",
        startsAt,
        endsAt,
        paymentId: req.body.paymentId,
        activatedById: req.user.id,
      },
    });

    await tx.user.update({
      where: { id: user.id },
      data: {
        isPremium: true,
        premiumExpiresAt: endsAt,
      },
    });

    await tx.auditLog.create({
      data: {
        actorUserId: req.user.id,
        action: "activate_premium",
        targetType: "user",
        targetId: user.id,
        metadata: { endsAt },
      },
    });

    return entitlement;
  });

  res.status(201).json({ data: result });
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

module.exports = {
  createPaymentIntentPlaceholder,
  activateManually,
  myPremium,
};
