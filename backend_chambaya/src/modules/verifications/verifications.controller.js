const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { createManyNotifications, createNotification } = require("../../services/notification.service");

const create = asyncHandler(async (req, res) => {
  if (!req.user.mainProfessionId) {
    throw new ApiError(403, "Only providers can request verification");
  }

  const existing = await prisma.profileVerificationRequest.findFirst({
    where: { userId: req.user.id, status: "PENDING" },
  });

  if (existing) throw new ApiError(409, "You already have a pending verification request");

  const request = await prisma.profileVerificationRequest.create({
    data: {
      userId: req.user.id,
      documentNumber: req.body.documentNumber,
      livenessPassed: req.body.livenessPassed,
      smileProbability: req.body.smileProbability,
      livenessCheckedAt: new Date(),
      selfieUrl: req.body.selfieUrl,
      selfieCloudinaryPublicId: req.body.selfieCloudinaryPublicId,
      documentFrontUrl: req.body.documentFrontUrl,
      documentFrontCloudinaryPublicId: req.body.documentFrontCloudinaryPublicId,
      documentBackUrl: req.body.documentBackUrl,
      documentBackCloudinaryPublicId: req.body.documentBackCloudinaryPublicId,
      note: req.body.note,
    },
    include: { user: { select: { id: true, name: true, email: true, profilePicture: true } } },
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
      title: "Nueva verificación de perfil",
      body: `${req.user.name} quiere verificar su identidad.`,
      relatedEntityType: "profile_verification",
      relatedEntityId: request.id,
    }))
  );

  res.status(201).json({ data: request });
});

const mine = asyncHandler(async (req, res) => {
  const requests = await prisma.profileVerificationRequest.findMany({
    where: { userId: req.user.id },
    orderBy: { createdAt: "desc" },
  });

  res.json({ data: requests });
});

const listPending = asyncHandler(async (req, res) => {
  const requests = await prisma.profileVerificationRequest.findMany({
    where: { status: "PENDING" },
    include: {
      user: {
        select: {
          id: true,
          name: true,
          email: true,
          profilePicture: true,
          mainProfession: true,
          district: true,
        },
      },
    },
    orderBy: { createdAt: "asc" },
  });

  res.json({ data: requests });
});

const review = asyncHandler(async (req, res) => {
  const request = await prisma.profileVerificationRequest.findUnique({
    where: { id: req.params.id },
    include: { user: true },
  });

  if (!request) throw new ApiError(404, "Verification request not found");
  if (request.status !== "PENDING") throw new ApiError(400, "Request already reviewed");

  const status = req.body.status;
  const updated = await prisma.profileVerificationRequest.update({
    where: { id: request.id },
    data: {
      status,
      reviewedById: req.user.id,
      reviewedAt: new Date(),
      note: req.body.note ?? request.note,
    },
  });

  await prisma.auditLog.create({
    data: {
      actorUserId: req.user.id,
      action: `profile_verification_${status.toLowerCase()}`,
      targetType: "profile_verification",
      targetId: request.id,
      metadata: {
        documentNumber: request.documentNumber,
        livenessPassed: request.livenessPassed,
        smileProbability: request.smileProbability,
      },
    },
  });

  await createNotification(req.app, {
    userId: request.userId,
    type: "PREMIUM_ACTIVATED",
    title: status === "APPROVED" ? "Perfil verificado" : "Verificacion rechazada",
    body:
      status === "APPROVED"
        ? "Tus datos fueron verificados. Ya puedes activar Premium."
        : "Tu solicitud de verificación fue revisada.",
    relatedEntityType: "profile_verification",
    relatedEntityId: request.id,
  });

  res.json({ data: updated });
});

module.exports = {
  create,
  mine,
  listPending,
  review,
};
