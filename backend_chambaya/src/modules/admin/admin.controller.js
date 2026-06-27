const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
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
        profilePicture: true,
        isActive: true,
        isPremium: true,
        averageRating: true,
        totalReviews: true,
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

const dashboardStats = asyncHandler(async (req, res) => {
  const [
    users,
    providers,
    activeUsers,
    suspendedUsers,
    workPosts,
    activeWorkPosts,
    providerPosts,
    pendingReports,
    pendingVerifications,
    completedDeals,
    paidPayments,
  ] = await Promise.all([
    prisma.user.count({ where: { deletedAt: null } }),
    prisma.user.count({ where: { mainProfessionId: { not: null }, deletedAt: null } }),
    prisma.user.count({ where: { isActive: true, deletedAt: null } }),
    prisma.user.count({ where: { isActive: false, deletedAt: null } }),
    prisma.workPost.count({ where: { status: { not: "DELETED" } } }),
    prisma.workPost.count({ where: { status: "ACTIVE" } }),
    prisma.providerPost.count({ where: { status: { not: "DELETED" } } }),
    prisma.report.count({ where: { status: "PENDING" } }),
    prisma.profileVerificationRequest.count({ where: { status: "PENDING" } }),
    prisma.deal.count({ where: { status: "COMPLETED" } }),
    prisma.payment.aggregate({ where: { status: "PAID" }, _sum: { amount: true }, _count: { id: true } }),
  ]);

  const recentAuditLogs = await prisma.auditLog.findMany({
    include: { actor: { select: { id: true, name: true, email: true } } },
    orderBy: { createdAt: "desc" },
    take: 8,
  });

  res.json({
    data: {
      users,
      providers,
      activeUsers,
      suspendedUsers,
      workPosts,
      activeWorkPosts,
      providerPosts,
      pendingReports,
      pendingVerifications,
      completedDeals,
      premiumRevenue: paidPayments._sum.amount || 0,
      premiumPayments: paidPayments._count.id,
      recentAuditLogs,
    },
  });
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

const listWorkPosts = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = req.query.status ? { status: req.query.status } : { status: { not: "DELETED" } };
  const [total, posts] = await Promise.all([
    prisma.workPost.count({ where }),
    prisma.workPost.findMany({
      where,
      include: {
        client: { select: { id: true, name: true, email: true, profilePicture: true } },
        district: true,
        images: { orderBy: { sortOrder: "asc" } },
        professions: { include: { profession: true } },
      },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: posts, meta: { total, page, limit } });
});

const listProviderPosts = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = req.query.status ? { status: req.query.status } : { status: { not: "DELETED" } };
  const [total, posts] = await Promise.all([
    prisma.providerPost.count({ where }),
    prisma.providerPost.findMany({
      where,
      include: {
        provider: { select: { id: true, name: true, email: true, profilePicture: true } },
        images: { orderBy: { sortOrder: "asc" } },
        _count: { select: { likes: true, comments: true } },
      },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: posts, meta: { total, page, limit } });
});

const listComments = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = req.query.status ? { status: req.query.status } : { status: { not: "DELETED" } };
  const [total, comments] = await Promise.all([
    prisma.providerPostComment.count({ where }),
    prisma.providerPostComment.findMany({
      where,
      include: {
        user: { select: { id: true, name: true, email: true, profilePicture: true } },
        providerPost: { select: { id: true, description: true, providerId: true } },
      },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: comments, meta: { total, page, limit } });
});

const updateModerationStatus = (modelName, targetType) =>
  asyncHandler(async (req, res) => {
    const updated = await prisma[modelName].update({
      where: { id: req.params.id },
      data: { status: req.body.status },
    });

    await prisma.auditLog.create({
      data: {
        actorUserId: req.user.id,
        action: `${targetType}_${req.body.status.toLowerCase()}`,
        targetType,
        targetId: req.params.id,
        metadata: { note: req.body.note },
      },
    });

    res.json({ data: updated });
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

const setReviewStatus = asyncHandler(async (req, res) => {
  const review = await prisma.review.findUnique({ where: { id: req.params.id } });

  if (!review) throw new ApiError(404, "Review not found");

  const updated = await prisma.review.update({
    where: { id: review.id },
    data: { status: req.body.status },
  });

  await prisma.auditLog.create({
    data: {
      actorUserId: req.user.id,
      action: `review_${req.body.status.toLowerCase()}`,
      targetType: "review",
      targetId: review.id,
    },
  });

  if (req.body.status === "HIDDEN" || req.body.status === "DELETED") {
    const aggregate = await prisma.review.aggregate({
      where: { reviewedUserId: review.reviewedUserId, status: "ACTIVE" },
      _avg: { rating: true },
      _count: { id: true },
    });

    await prisma.user.update({
      where: { id: review.reviewedUserId },
      data: {
        averageRating: aggregate._avg.rating || 0,
        totalReviews: aggregate._count.id,
      },
    });
  }

  res.json({ data: updated });
});

module.exports = {
  createAdmin,
  dashboardStats,
  listUsers,
  setUserActive,
  listWorkPosts,
  listProviderPosts,
  listComments,
  setWorkPostStatus: updateModerationStatus("workPost", "work_post"),
  setProviderPostStatus: updateModerationStatus("providerPost", "provider_post"),
  setCommentStatus: updateModerationStatus("providerPostComment", "comment"),
  listAuditLogs,
  setReviewStatus,
};
