const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");

const listMine = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = { userId: req.user.id };

  const [total, notifications] = await Promise.all([
    prisma.notification.count({ where }),
    prisma.notification.findMany({
      where,
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: notifications, meta: { total, page, limit } });
});

const markRead = asyncHandler(async (req, res) => {
  const { count } = await prisma.notification.updateMany({
    where: { id: req.params.id, userId: req.user.id },
    data: { isRead: true, readAt: new Date() },
  });

  if (count === 0) throw new ApiError(404, "Notification not found");

  const notification = await prisma.notification.findUnique({
    where: { id: req.params.id },
  });

  res.json({ data: notification });
});

const markAllRead = asyncHandler(async (req, res) => {
  await prisma.notification.updateMany({
    where: { userId: req.user.id, isRead: false },
    data: { isRead: true, readAt: new Date() },
  });

  res.status(204).send();
});

const registerDevice = asyncHandler(async (req, res) => {
  const device = await prisma.deviceToken.upsert({
    where: { token: req.body.token },
    update: {
      userId: req.user.id,
      platform: req.body.platform,
      isActive: true,
      lastUsedAt: new Date(),
    },
    create: {
      userId: req.user.id,
      token: req.body.token,
      platform: req.body.platform,
      lastUsedAt: new Date(),
    },
  });

  res.status(201).json({ data: device });
});

module.exports = {
  listMine,
  markRead,
  markAllRead,
  registerDevice,
};
