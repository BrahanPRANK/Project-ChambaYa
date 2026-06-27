const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const { createNotification } = require("../../services/notification.service");

const create = asyncHandler(async (req, res) => {
  const deal = await prisma.deal.findUnique({ where: { id: req.body.dealId } });

  if (!deal) throw new ApiError(404, "Deal not found");
  if (deal.status !== "COMPLETED") throw new ApiError(400, "Deal must be completed before review");
  if (![deal.clientId, deal.providerId].includes(req.user.id)) {
    throw new ApiError(403, "No permission for this deal");
  }

  const reviewedUserId = req.user.id === deal.clientId ? deal.providerId : deal.clientId;

  const review = await prisma.review.create({
    data: {
      dealId: deal.id,
      reviewerId: req.user.id,
      reviewedUserId,
      rating: Number(req.body.rating),
      comment: req.body.comment,
    },
    include: {
      reviewer: { select: { id: true, name: true, profilePicture: true } },
      reviewed: { select: { id: true, name: true, profilePicture: true } },
    },
  });

  const aggregate = await prisma.review.aggregate({
    where: { reviewedUserId, status: "ACTIVE" },
    _avg: { rating: true },
    _count: { id: true },
  });

  await prisma.user.update({
    where: { id: reviewedUserId },
    data: {
      averageRating: aggregate._avg.rating || 0,
      totalReviews: aggregate._count.id,
    },
  });

  await createNotification(req.app, {
    userId: reviewedUserId,
    type: "NEW_REVIEW",
    title: "Nueva reseña",
    relatedEntityType: "review",
    relatedEntityId: review.id,
  });

  res.status(201).json({ data: review });
});

const listForUser = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = {
    reviewedUserId: req.params.userId,
    status: "ACTIVE",
  };

  const [total, reviews] = await Promise.all([
    prisma.review.count({ where }),
    prisma.review.findMany({
      where,
      include: { reviewer: { select: { id: true, name: true, profilePicture: true } } },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: reviews, meta: { total, page, limit } });
});

module.exports = {
  create,
  listForUser,
};
