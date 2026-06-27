const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const { createManyNotifications } = require("../../services/notification.service");
const { deleteCloudinaryAsset } = require("../../services/cloudinary.service");

const ensureParticipant = async (conversationId, userId) => {
  const participant = await prisma.conversationParticipant.findUnique({
    where: { conversationId_userId: { conversationId, userId } },
  });

  if (!participant) throw new ApiError(403, "You are not part of this conversation");
};

const startDirect = asyncHandler(async (req, res) => {
  const otherUserId = req.body.userId;

  if (!otherUserId || otherUserId === req.user.id) {
    throw new ApiError(400, "Valid userId is required");
  }

  const otherUser = await prisma.user.findFirst({
    where: { id: otherUserId, isActive: true, deletedAt: null },
  });

  if (!otherUser) throw new ApiError(404, "User not found");

  const existing = await prisma.conversation.findFirst({
    where: {
      type: "DIRECT",
      participants: {
        every: { userId: { in: [req.user.id, otherUserId] } },
      },
      AND: [
        { participants: { some: { userId: req.user.id } } },
        { participants: { some: { userId: otherUserId } } },
      ],
    },
    include: {
      participants: { include: { user: { select: { id: true, name: true, profilePicture: true } } } },
    },
  });

  if (existing) return res.json({ data: existing });

  const conversation = await prisma.conversation.create({
    data: {
      type: "DIRECT",
      participants: {
        create: [{ userId: req.user.id }, { userId: otherUserId }],
      },
    },
    include: {
      participants: { include: { user: { select: { id: true, name: true, profilePicture: true } } } },
    },
  });

  res.status(201).json({ data: conversation });
});

const startFromApplication = asyncHandler(async (req, res) => {
  const application = await prisma.application.findUnique({
    where: { id: req.body.applicationId },
    include: { workPost: true },
  });

  if (!application) throw new ApiError(404, "Application not found");
  if (application.workPost.clientId !== req.user.id && application.providerId !== req.user.id) {
    throw new ApiError(403, "No permission for this application");
  }

  const conversation = await prisma.conversation.create({
    data: {
      type: "WORK_POST",
      workPostId: application.workPostId,
      participants: {
        create: [{ userId: application.workPost.clientId }, { userId: application.providerId }],
      },
    },
    include: {
      participants: { include: { user: { select: { id: true, name: true, profilePicture: true } } } },
      workPost: true,
    },
  });

  res.status(201).json({ data: conversation });
});

const listMine = asyncHandler(async (req, res) => {
  const conversations = await prisma.conversation.findMany({
    where: {
      participants: { some: { userId: req.user.id, archived: false } },
    },
    include: {
      workPost: true,
      participants: { include: { user: { select: { id: true, name: true, profilePicture: true } } } },
      messages: {
        orderBy: { createdAt: "desc" },
        take: 1,
      },
    },
    orderBy: { updatedAt: "desc" },
  });

  res.json({ data: conversations });
});

const listMessages = asyncHandler(async (req, res) => {
  await ensureParticipant(req.params.id, req.user.id);

  const { skip, take, page, limit } = getPagination(req.query);

  const [total, messages] = await Promise.all([
    prisma.message.count({ where: { conversationId: req.params.id } }),
    prisma.message.findMany({
      where: { conversationId: req.params.id },
      include: { sender: { select: { id: true, name: true, profilePicture: true } } },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  await prisma.conversationParticipant.update({
    where: { conversationId_userId: { conversationId: req.params.id, userId: req.user.id } },
    data: { lastReadAt: new Date() },
  });

  const { count } = await prisma.message.updateMany({
    where: {
      conversationId: req.params.id,
      senderId: { not: req.user.id },
      seenAt: null,
      isDeleted: false,
    },
    data: { seenAt: new Date() },
  });

  if (count > 0) {
    req.app.get("io")?.to(req.params.id).emit("messages:seen", {
      conversationId: req.params.id,
      userId: req.user.id,
      seenAt: new Date(),
    });
  }

  res.json({ data: messages.reverse(), meta: { total, page, limit } });
});

const sendMessage = asyncHandler(async (req, res) => {
  await ensureParticipant(req.params.id, req.user.id);

  const message = await prisma.message.create({
    data: {
      conversationId: req.params.id,
      senderId: req.user.id,
      type: req.body.type || (req.body.imageUrl ? "IMAGE" : "TEXT"),
      content: req.body.content,
      imageUrl: req.body.imageUrl,
      cloudinaryPublicId: req.body.cloudinaryPublicId,
    },
    include: { sender: { select: { id: true, name: true, profilePicture: true } } },
  });

  await prisma.conversation.update({
    where: { id: req.params.id },
    data: { updatedAt: new Date() },
  });

  const allParticipants = await prisma.conversationParticipant.findMany({
    where: { conversationId: req.params.id },
  });
  const recipients = allParticipants.filter((participant) => participant.userId !== req.user.id);

  await createManyNotifications(
    req.app,
    recipients.map((participant) => ({
      userId: participant.userId,
      type: "NEW_MESSAGE",
      title: "Nuevo mensaje",
      relatedEntityType: "message",
      relatedEntityId: message.id,
    }))
  );

  const io = req.app.get("io");
  io?.to(req.params.id).emit("message:new", message);
  allParticipants.forEach((participant) => {
    io?.to(`user:${participant.userId}`).emit("message:new", message);
  });

  res.status(201).json({ data: message });
});

const updateMessage = asyncHandler(async (req, res) => {
  const message = await prisma.message.findUnique({ where: { id: req.params.messageId } });

  if (!message || message.isDeleted) throw new ApiError(404, "Message not found");
  if (message.senderId !== req.user.id) throw new ApiError(403, "Only sender can edit this message");

  const updated = await prisma.message.update({
    where: { id: message.id },
    data: {
      content: req.body.content,
      isEdited: true,
    },
  });

  const participants = await prisma.conversationParticipant.findMany({
    where: { conversationId: message.conversationId },
  });
  const io = req.app.get("io");
  io?.to(message.conversationId).emit("message:updated", updated);
  participants.forEach((participant) => {
    io?.to(`user:${participant.userId}`).emit("message:updated", updated);
  });
  res.json({ data: updated });
});

const deleteMessage = asyncHandler(async (req, res) => {
  const message = await prisma.message.findUnique({ where: { id: req.params.messageId } });

  if (!message || message.isDeleted) throw new ApiError(404, "Message not found");
  if (message.senderId !== req.user.id) throw new ApiError(403, "Only sender can delete this message");

  if (message.cloudinaryPublicId) {
    deleteCloudinaryAsset(message.cloudinaryPublicId).catch(() => {});
  }

  const updated = await prisma.message.update({
    where: { id: message.id },
    data: {
      isDeleted: true,
      deletedAt: new Date(),
      content: null,
      imageUrl: null,
      cloudinaryPublicId: null,
    },
  });

  const participants = await prisma.conversationParticipant.findMany({
    where: { conversationId: message.conversationId },
  });
  const io = req.app.get("io");
  io?.to(message.conversationId).emit("message:deleted", updated);
  participants.forEach((participant) => {
    io?.to(`user:${participant.userId}`).emit("message:deleted", updated);
  });
  res.status(204).send();
});

const toggleMute = asyncHandler(async (req, res) => {
  await ensureParticipant(req.params.id, req.user.id);

  const participant = await prisma.conversationParticipant.update({
    where: { conversationId_userId: { conversationId: req.params.id, userId: req.user.id } },
    data: { muted: req.body.muted },
  });

  res.json({ data: { muted: participant.muted } });
});

const toggleArchive = asyncHandler(async (req, res) => {
  await ensureParticipant(req.params.id, req.user.id);

  const participant = await prisma.conversationParticipant.update({
    where: { conversationId_userId: { conversationId: req.params.id, userId: req.user.id } },
    data: {
      archived: req.body.archived,
      archivedAt: req.body.archived ? new Date() : null,
    },
  });

  res.json({ data: { archived: participant.archived } });
});

module.exports = {
  startDirect,
  startFromApplication,
  listMine,
  listMessages,
  sendMessage,
  updateMessage,
  deleteMessage,
  toggleMute,
  toggleArchive,
  ensureParticipant,
};
