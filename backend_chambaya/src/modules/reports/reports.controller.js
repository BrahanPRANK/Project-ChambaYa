const prisma = require("../../config/prisma");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const { createManyNotifications, createNotification } = require("../../services/notification.service");

const create = asyncHandler(async (req, res) => {
  const evidenceImages = Array.isArray(req.body.evidenceImages)
    ? req.body.evidenceImages.map((image) => ({
        imageUrl: image.imageUrl || image.url,
        cloudinaryPublicId: image.cloudinaryPublicId,
      }))
    : [];

  const report = await prisma.report.create({
    data: {
      reporterId: req.user.id,
      reportedUserId: req.body.reportedUserId,
      targetType: req.body.targetType,
      targetId: req.body.targetId,
      reason: req.body.reason,
      description: req.body.description,
      evidenceImages,
    },
  });

  const admins = await prisma.admin.findMany({
    where: { isActive: true },
    select: { userId: true },
  });

  await createManyNotifications(
    req.app,
    admins.map((admin) => ({
      userId: admin.userId,
      type: "NEW_APPLICATION",
      title: "Nuevo reporte",
      body: "Un usuario envio un reporte para revision.",
      relatedEntityType: "report",
      relatedEntityId: report.id,
    }))
  );

  res.status(201).json({ data: report });
});

const list = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = req.query.status ? { status: req.query.status } : {};

  const [total, reports] = await Promise.all([
    prisma.report.count({ where }),
    prisma.report.findMany({
      where,
      include: {
        reporter: { select: { id: true, name: true, email: true } },
        reportedUser: { select: { id: true, name: true, email: true } },
        reviewedBy: { select: { id: true, name: true, email: true } },
      },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: reports, meta: { total, page, limit } });
});

const review = asyncHandler(async (req, res) => {
  const existing = await prisma.report.findUnique({
    where: { id: req.params.id },
    include: { reportedUser: true },
  });

  if (!existing) {
    res.status(404).json({ message: "Report not found" });
    return;
  }

  const shouldSuspend = Boolean(req.body.suspendUser) || req.body.status === "USER_SUSPENDED";

  const report = await prisma.$transaction(async (tx) => {
    const updated = await tx.report.update({
      where: { id: req.params.id },
      data: {
        status: req.body.status,
        reviewedById: req.user.id,
        reviewedAt: new Date(),
      },
    });

    if (shouldSuspend && existing.reportedUserId) {
      await tx.user.update({
        where: { id: existing.reportedUserId },
        data: { isActive: false },
      });
    }

    await tx.auditLog.create({
      data: {
        actorUserId: req.user.id,
        action: shouldSuspend ? "report_user_suspended" : `report_${req.body.status.toLowerCase()}`,
        targetType: "report",
        targetId: existing.id,
        metadata: {
          reportedUserId: existing.reportedUserId,
          note: req.body.note,
          suspendUser: shouldSuspend,
        },
      },
    });

    return updated;
  });

  if (shouldSuspend && existing.reportedUserId) {
    await createNotification(req.app, {
      userId: existing.reportedUserId,
      type: "PREMIUM_EXPIRED",
      title: "Cuenta suspendida",
      body: "Tu cuenta fue suspendida despues de revisar un reporte.",
      relatedEntityType: "report",
      relatedEntityId: existing.id,
    });
  }

  res.json({ data: report });
});

module.exports = {
  create,
  list,
  review,
};
