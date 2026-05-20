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

    socket.on("typing:start", (conversationId) => {
      socket.to(conversationId).emit("typing:start", {
        conversationId,
        userId: socket.user.id,
      });
    });

    socket.on("typing:stop", (conversationId) => {
      socket.to(conversationId).emit("typing:stop", {
        conversationId,
        userId: socket.user.id,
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
