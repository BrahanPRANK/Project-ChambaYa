const prisma = require("../../config/prisma");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");

const createAdmin = asyncHandler(async (req, res) => {
  const admin = await prisma.admin.create({
    data: {
      userId: req.body.userId,
      role: req.body.role || "MODERATOR",
    },
    include: { user: { select: { id: true, name: true, email: true } } },
  });

  await prisma.auditLog.create({
    data: {
      actorUserId: req.user.id,
      action: "create_admin",
      targetType: "user",
      targetId: req.body.userId,
      metadata: { role: admin.role },
    },
  });

  res.status(201).json({ data: admin });
});

const listUsers = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const search = req.query.search?.trim();
  const where = search
    ? {
        OR: [
          { name: { contains: search, mode: "insensitive" } },
          { email: { contains: search, mode: "insensitive" } },
        ],
      }
    : {};

  const [total, users] = await Promise.all([
    prisma.user.count({ where }),
    prisma.user.findMany({
      where,
      select: {
        id: true,
        email: true,
        name: true,
        isActive: true,
        isPremium: true,
        mainProfession: true,
        district: true,
        createdAt: true,
      },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: users, meta: { total, page, limit } });
});

const setUserActive = asyncHandler(async (req, res) => {
  const user = await prisma.user.update({
    where: { id: req.params.id },
    data: { isActive: Boolean(req.body.isActive) },
  });

  await prisma.auditLog.create({
    data: {
      actorUserId: req.user.id,
      action: req.body.isActive ? "activate_user" : "suspend_user",
      targetType: "user",
      targetId: user.id,
    },
  });

  res.json({ data: user });
});

const listAuditLogs = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);

  const [total, logs] = await Promise.all([
    prisma.auditLog.count(),
    prisma.auditLog.findMany({
      include: { actor: { select: { id: true, name: true, email: true } } },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: logs, meta: { total, page, limit } });
});

module.exports = {
  createAdmin,
  listUsers,
  setUserActive,
  listAuditLogs,
};
