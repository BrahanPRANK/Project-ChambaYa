const prisma = require("../config/prisma");
const { verifyAccessToken } = require("../utils/tokens");

const registerSocket = (io) => {
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth?.token;

      if (!token) return next(new Error("Authentication token required"));

      const payload = verifyAccessToken(token);
      const user = await prisma.user.findFirst({
        where: { id: payload.sub, isActive: true, deletedAt: null },
      });

      if (!user) return next(new Error("User not found"));

      socket.user = user;
      return next();
    } catch (error) {
      return next(error);
    }
  });

  io.on("connection", async (socket) => {
    socket.join(`user:${socket.user.id}`);

    await prisma.userPresence.upsert({
      where: { userId: socket.user.id },
      update: {
        isOnline: true,
        socketId: socket.id,
        lastSeenAt: new Date(),
      },
      create: {
        userId: socket.user.id,
        isOnline: true,
        socketId: socket.id,
        lastSeenAt: new Date(),
      },
    });

    socket.broadcast.emit("presence:update", {
      userId: socket.user.id,
      isOnline: true,
    });

    socket.on("conversation:join", async (conversationId) => {
      const participant = await prisma.conversationParticipant.findUnique({
        where: {
          conversationId_userId: {
            conversationId,
            userId: socket.user.id,
          },
        },
      });

      if (participant) {
        socket.join(conversationId);
      }
    });

    socket.on("conversation:leave", (conversationId) => {
      socket.leave(conversationId);
    });

    socket.on("typing:start", async (conversationId) => {
      const participants = await prisma.conversationParticipant.findMany({
        where: { conversationId, userId: { not: socket.user.id } },
        select: { userId: true },
      });
      const payload = {
        conversationId,
        userId: socket.user.id,
      };
      socket.to(conversationId).emit("typing:start", {
        conversationId,
        userId: socket.user.id,
      });
      participants.forEach((participant) => {
        socket.to(`user:${participant.userId}`).emit("typing:start", payload);
      });
    });

    socket.on("typing:stop", async (conversationId) => {
      const participants = await prisma.conversationParticipant.findMany({
        where: { conversationId, userId: { not: socket.user.id } },
        select: { userId: true },
      });
      const payload = {
        conversationId,
        userId: socket.user.id,
      };
      socket.to(conversationId).emit("typing:stop", {
        conversationId,
        userId: socket.user.id,
      });
      participants.forEach((participant) => {
        socket.to(`user:${participant.userId}`).emit("typing:stop", payload);
      });
    });

    socket.on("disconnect", async () => {
      await prisma.userPresence.upsert({
        where: { userId: socket.user.id },
        update: {
          isOnline: false,
          socketId: null,
          lastSeenAt: new Date(),
        },
        create: {
          userId: socket.user.id,
          isOnline: false,
          lastSeenAt: new Date(),
        },
      });

      socket.broadcast.emit("presence:update", {
        userId: socket.user.id,
        isOnline: false,
      });
    });
  });
};

module.exports = registerSocket;
