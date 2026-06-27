const prisma = require("../config/prisma");

const createNotification = async (app, data) => {
  const notification = await prisma.notification.create({ data });
  app?.get("io")?.to(`user:${data.userId}`).emit("notification:new", notification);
  return notification;
};

const createManyNotifications = async (app, items) => {
  const notifications = [];

  for (const item of items) {
    notifications.push(await createNotification(app, item));
  }

  return notifications;
};

module.exports = {
  createNotification,
  createManyNotifications,
};
