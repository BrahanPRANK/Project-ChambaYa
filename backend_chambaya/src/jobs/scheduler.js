const cron = require("node-cron");
const prisma = require("../config/prisma");
const { createNotification } = require("../services/notification.service");

const expirePremium = async (app) => {
  const now = new Date();

  const expiredEntitlements = await prisma.premiumEntitlement.findMany({
    where: {
      status: "ACTIVE",
      endsAt: { lte: now },
    },
    select: { id: true, userId: true },
  });

  const userIds = [...new Set(expiredEntitlements.map((item) => item.userId))];

  if (!userIds.length) return;

  await prisma.$transaction([
    prisma.premiumEntitlement.updateMany({
      where: { id: { in: expiredEntitlements.map((item) => item.id) } },
      data: { status: "EXPIRED" },
    }),
    prisma.user.updateMany({
      where: {
        id: { in: userIds },
        premiumExpiresAt: { lte: now },
      },
      data: { isPremium: false },
    }),
  ]);

  for (const userId of userIds) {
    await createNotification(app, {
      userId,
      type: "PREMIUM_EXPIRED",
      title: "Premium vencido",
      body: "Tu premium de ChambaYa ha vencido. Renueva para seguir disfrutando de los beneficios.",
      relatedEntityType: "premium",
    });
  }
};

const startScheduler = (app) => {
  cron.schedule("0 2 * * *", () => {
    console.log("[scheduler] Running premium expiry check...");
    expirePremium(app).catch((error) =>
      console.error("[scheduler] Premium expiry failed:", error.message)
    );
  });

  console.log("[scheduler] Premium expiry scheduled daily at 02:00");
};

module.exports = { startScheduler, expirePremium };
