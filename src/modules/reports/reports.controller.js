const prisma = require("../../config/prisma");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");

const create = asyncHandler(async (req, res) => {
  const report = await prisma.report.create({
    data: {
      reporterId: req.user.id,
      reportedUserId: req.body.reportedUserId,
      targetType: req.body.targetType,
      targetId: req.body.targetId,
      reason: req.body.reason,
      description: req.body.description,
    },
  });

  res.status(201).json({ data: report });
});

const list = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const where = req.query.status ? { status: req.query.status } : {};

  const [total, reports] = await Promise.all([
    prisma.report.count({ where }),
    prisma.report.findMany({
      where,
      include: {
        reporter: { select: { id: true, name: true, email: true } },
        reportedUser: { select: { id: true, name: true, email: true } },
        reviewedBy: { select: { id: true, name: true, email: true } },
      },
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: reports, meta: { total, page, limit } });
});

const review = asyncHandler(async (req, res) => {
  const report = await prisma.report.update({
    where: { id: req.params.id },
    data: {
      status: req.body.status,
      reviewedById: req.user.id,
      reviewedAt: new Date(),
    },
  });

  res.json({ data: report });
});

module.exports = {
  create,
  list,
  review,
};
