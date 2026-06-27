const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { createNotification } = require("../../services/notification.service");

const create = asyncHandler(async (req, res) => {
  if (!req.user.mainProfessionId) {
    throw new ApiError(403, "Only providers can apply to work posts");
  }

  const workPost = await prisma.workPost.findFirst({
    where: { id: req.params.workPostId, status: "ACTIVE" },
  });

  if (!workPost) throw new ApiError(404, "Active work post not found");
  if (workPost.clientId === req.user.id) throw new ApiError(400, "You cannot apply to your own post");

  const existing = await prisma.application.findUnique({
    where: {
      workPostId_providerId: {
        workPostId: workPost.id,
        providerId: req.user.id,
      },
    },
    include: {
      provider: {
        select: {
          id: true,
          name: true,
          profilePicture: true,
          mainProfession: true,
          district: true,
        },
      },
      workPost: true,
    },
  });

  if (existing) {
    return res.status(200).json({ data: existing, alreadyApplied: true });
  }

  const application = await prisma.application.create({
    data: {
      workPostId: workPost.id,
      providerId: req.user.id,
    },
    include: {
      provider: {
        select: {
          id: true,
          name: true,
          profilePicture: true,
          mainProfession: true,
          district: true,
        },
      },
      workPost: true,
    },
  });

  await createNotification(req.app, {
    userId: workPost.clientId,
    type: "NEW_APPLICATION",
    title: "Nueva postulacion",
    relatedEntityType: "application",
    relatedEntityId: application.id,
  });

  res.status(201).json({ data: application });
});

const myApplications = asyncHandler(async (req, res) => {
  const applications = await prisma.application.findMany({
    where: { providerId: req.user.id },
    include: { workPost: { include: { district: true, professions: { include: { profession: true } } } } },
    orderBy: { createdAt: "desc" },
  });

  res.json({ data: applications });
});

const updateStatus = asyncHandler(async (req, res) => {
  const application = await prisma.application.findUnique({
    where: { id: req.params.id },
    include: { workPost: true },
  });

  if (!application) throw new ApiError(404, "Application not found");
  if (application.workPost.clientId !== req.user.id && application.providerId !== req.user.id) {
    throw new ApiError(403, "No permission for this application");
  }

  const allowedByClient = ["ACCEPTED", "REJECTED"];
  const allowedByProvider = ["CANCELLED"];
  const requested = req.body.status;

  if (application.workPost.clientId === req.user.id && !allowedByClient.includes(requested)) {
    throw new ApiError(400, "Invalid client status");
  }

  if (application.providerId === req.user.id && !allowedByProvider.includes(requested)) {
    throw new ApiError(400, "Invalid provider status");
  }

  const updated = await prisma.application.update({
    where: { id: application.id },
    data: { status: requested },
  });

  if (requested === "ACCEPTED" || requested === "REJECTED") {
    await createNotification(req.app, {
      userId: application.providerId,
      type: "NEW_APPLICATION",
      title: requested === "ACCEPTED" ? "Solicitud aceptada" : "Solicitud rechazada",
      body: application.workPost.title,
      relatedEntityType: "application",
      relatedEntityId: application.id,
    });
  }

  res.json({ data: updated });
});

module.exports = {
  create,
  myApplications,
  updateStatus,
};
