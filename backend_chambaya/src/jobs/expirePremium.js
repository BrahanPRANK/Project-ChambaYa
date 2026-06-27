const prisma = require("../config/prisma");

async function expirePremium() {
  const now = new Date();

  const expiredEntitlements = await prisma.premiumEntitlement.findMany({
    where: {
      status: "ACTIVE",
      endsAt: { lte: now },
    },
    select: { id: true, userId: true },
  });

  const userIds = [...new Set(expiredEntitlements.map((item) => item.userId))];

  if (!userIds.length) {
    console.log("Expired premium users: 0");
    return;
  }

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
      data: {
        isPremium: false,
      },
    }),
    prisma.notification.createMany({
      data: userIds.map((userId) => ({
        userId,
        type: "PREMIUM_EXPIRED",
        title: "Premium vencido",
        body: "Tu premium de ChambaYa ha vencido.",
        relatedEntityType: "premium",
      })),
    }),
  ]);

  console.log(`Expired premium users: ${userIds.length}`);
}

expirePremium()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
