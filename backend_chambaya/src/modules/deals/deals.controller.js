const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { ensureParticipant } = require("../conversations/conversations.controller");
const { createNotification } = require("../../services/notification.service");

const include = {
  client: { select: { id: true, name: true, profilePicture: true } },
  provider: { select: { id: true, name: true, profilePicture: true, mainProfession: true } },
  workPost: true,
  application: true,
  reviews: true,
};

const create = asyncHandler(async (req, res) => {
  await ensureParticipant(req.body.conversationId, req.user.id);

  if (req.body.clientId === req.body.providerId) {
    throw new ApiError(400, "Client and provider must be different users");
  }

  if (req.body.clientId !== req.user.id && req.body.providerId !== req.user.id) {
    throw new ApiError(403, "You must be part of the deal");
  }

  const participantCount = await prisma.conversationParticipant.count({
    where: {
      conversationId: req.body.conversationId,
      userId: { in: [req.body.clientId, req.body.providerId] },
    },
  });

  if (participantCount !== 2) {
    throw new ApiError(403, "Both users must be part of this conversation");
  }

  const existingActiveDeal = await prisma.deal.findFirst({
    where: {
      conversationId: req.body.conversationId,
      status: { in: ["PENDING", "ACCEPTED", "IN_PROGRESS"] },
    },
  });

  if (existingActiveDeal) {
    throw new ApiError(409, "There is already an active deal in this conversation");
  }

  const deal = await prisma.deal.create({
    data: {
      conversationId: req.body.conversationId,
      clientId: req.body.clientId,
      providerId: req.body.providerId,
      workPostId: req.body.workPostId,
      applicationId: req.body.applicationId,
      clientAcceptedAt: req.body.clientId === req.user.id ? new Date() : null,
      providerAcceptedAt: req.body.providerId === req.user.id ? new Date() : null,
    },
    include,
  });

  const otherUserId = deal.clientId === req.user.id ? deal.providerId : deal.clientId;
  await createNotification(req.app, {
    userId: otherUserId,
    type: "DEAL_ACCEPTED",
    title: "Nuevo trato propuesto",
    body: req.user.name,
    relatedEntityType: "deal",
    relatedEntityId: deal.id,
  });

  res.status(201).json({ data: deal });
});

const listMine = asyncHandler(async (req, res) => {
  const deals = await prisma.deal.findMany({
    where: {
      OR: [{ clientId: req.user.id }, { providerId: req.user.id }],
    },
    include,
    orderBy: { createdAt: "desc" },
  });

  res.json({ data: deals });
});

const accept = asyncHandler(async (req, res) => {
  const deal = await prisma.deal.findUnique({ where: { id: req.params.id } });

  if (!deal) throw new ApiError(404, "Deal not found");
  if (![deal.clientId, deal.providerId].includes(req.user.id)) {
    throw new ApiError(403, "No permission for this deal");
  }

  const data = {};
  if (deal.clientId === req.user.id) data.clientAcceptedAt = new Date();
  if (deal.providerId === req.user.id) data.providerAcceptedAt = new Date();

  const bothAccepted =
    (data.clientAcceptedAt || deal.clientAcceptedAt) &&
    (data.providerAcceptedAt || deal.providerAcceptedAt);

  if (bothAccepted) {
    data.status = "IN_PROGRESS";
    data.startedAt = deal.startedAt || new Date();
  } else {
    data.status = "ACCEPTED";
  }

  const updated = await prisma.deal.update({
    where: { id: deal.id },
    data,
    include,
  });

  const otherUserId = updated.clientId === req.user.id ? updated.providerId : updated.clientId;
  await createNotification(req.app, {
    userId: otherUserId,
    type: "DEAL_ACCEPTED",
    title: "Acuerdo aceptado",
    body: req.user.name,
    relatedEntityType: "deal",
    relatedEntityId: updated.id,
  });

  res.json({ data: updated });
});

const finish = asyncHandler(async (req, res) => {
  const deal = await prisma.deal.findUnique({ where: { id: req.params.id } });

  if (!deal) throw new ApiError(404, "Deal not found");
  if (![deal.clientId, deal.providerId].includes(req.user.id)) {
    throw new ApiError(403, "No permission for this deal");
  }

  const data = {};
  if (deal.clientId === req.user.id) data.clientFinishedAt = new Date();
  if (deal.providerId === req.user.id) data.providerFinishedAt = new Date();

  const bothFinished =
    (data.clientFinishedAt || deal.clientFinishedAt) &&
    (data.providerFinishedAt || deal.providerFinishedAt);

  if (bothFinished) {
    data.status = "COMPLETED";
    data.completedAt = deal.completedAt || new Date();
  }

  const updated = await prisma.deal.update({
    where: { id: deal.id },
    data,
    include,
  });

  const otherUserId = updated.clientId === req.user.id ? updated.providerId : updated.clientId;
  await createNotification(req.app, {
    userId: otherUserId,
    type: "DEAL_FINISHED",
    title: "Trabajo finalizado",
    body: req.user.name,
    relatedEntityType: "deal",
    relatedEntityId: updated.id,
  });

  if (updated.status === "COMPLETED") {
    await prisma.user.update({
      where: { id: updated.clientId },
      data: { completedDeals: { increment: 1 } },
    });
    await prisma.user.update({
      where: { id: updated.providerId },
      data: { completedDeals: { increment: 1 } },
    });
  }

  res.json({ data: updated });
});

const cancel = asyncHandler(async (req, res) => {
  const deal = await prisma.deal.findUnique({ where: { id: req.params.id } });

  if (!deal) throw new ApiError(404, "Deal not found");
  if (![deal.clientId, deal.providerId].includes(req.user.id)) {
    throw new ApiError(403, "No permission for this deal");
  }

  const updated = await prisma.deal.update({
    where: { id: deal.id },
    data: {
      status: "CANCELLED",
      cancelledById: req.user.id,
      cancelledAt: new Date(),
    },
    include,
  });

  const otherUserId = updated.clientId === req.user.id ? updated.providerId : updated.clientId;
  await createNotification(req.app, {
    userId: otherUserId,
    type: "DEAL_FINISHED",
    title: "Acuerdo cancelado",
    body: req.user.name,
    relatedEntityType: "deal",
    relatedEntityId: updated.id,
  });

  res.json({ data: updated });
});

module.exports = {
  create,
  listMine,
  accept,
  finish,
  cancel,
};
