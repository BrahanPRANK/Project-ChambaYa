const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const pick = require("../../utils/pick");
const { sanitizeUser } = require("../auth/auth.service");

const userInclude = {
  district: true,
  mainProfession: true,
  secondaryProfessions: {
    include: { profession: true },
  },
};

const getMe = asyncHandler(async (req, res) => {
  const user = await prisma.user.findUnique({
    where: { id: req.user.id },
    include: userInclude,
  });

  res.json({ data: sanitizeUser(user) });
});

const updateMe = asyncHandler(async (req, res) => {
  const data = pick(req.body, [
    "name",
    "profilePicture",
    "description",
    "yearsExperience",
    "districtId",
    "mainProfessionId",
    "availability",
  ]);

  const secondaryProfessionIds = Array.isArray(req.body.secondaryProfessionIds)
    ? req.body.secondaryProfessionIds
    : undefined;

  const user = await prisma.$transaction(async (tx) => {
    const updated = await tx.user.update({
      where: { id: req.user.id },
      data,
    });

    if (secondaryProfessionIds) {
      await tx.userSecondaryProfession.deleteMany({
        where: { userId: req.user.id },
      });

      const uniqueIds = [...new Set(secondaryProfessionIds)].filter(
        (id) => id && id !== data.mainProfessionId
      );

      if (uniqueIds.length) {
        await tx.userSecondaryProfession.createMany({
          data: uniqueIds.map((professionId) => ({
            userId: req.user.id,
            professionId,
          })),
          skipDuplicates: true,
        });
      }
    }

    return tx.user.findUnique({
      where: { id: updated.id },
      include: userInclude,
    });
  });

  res.json({ data: sanitizeUser(user) });
});

const getProvider = asyncHandler(async (req, res) => {
  const provider = await prisma.user.findFirst({
    where: {
      id: req.params.id,
      mainProfessionId: { not: null },
      isActive: true,
      deletedAt: null,
    },
    include: {
      ...userInclude,
      providerPosts: {
        where: { status: "ACTIVE" },
        include: { images: true, likes: true, comments: true },
        orderBy: { createdAt: "desc" },
        take: 20,
      },
      receivedReviews: {
        where: { status: "ACTIVE" },
        orderBy: { createdAt: "desc" },
        take: 20,
      },
    },
  });

  if (!provider) throw new ApiError(404, "Provider not found");

  res.json({ data: sanitizeUser(provider) });
});

const searchProviders = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const search = req.query.search?.trim();

  const where = {
    mainProfessionId: { not: null },
    isActive: true,
    deletedAt: null,
    ...(req.query.districtId ? { districtId: req.query.districtId } : {}),
    ...(req.query.professionId
      ? {
          OR: [
            { mainProfessionId: req.query.professionId },
            { secondaryProfessions: { some: { professionId: req.query.professionId } } },
          ],
        }
      : {}),
    ...(search
      ? {
          OR: [
            { name: { contains: search, mode: "insensitive" } },
            { mainProfession: { name: { contains: search, mode: "insensitive" } } },
            {
              secondaryProfessions: {
                some: { profession: { name: { contains: search, mode: "insensitive" } } },
              },
            },
          ],
        }
      : {}),
  };

  const [total, providers] = await Promise.all([
    prisma.user.count({ where }),
    prisma.user.findMany({
      where,
      include: userInclude,
      orderBy: [{ isPremium: "desc" }, { premiumExpiresAt: "desc" }, { createdAt: "desc" }],
      skip,
      take,
    }),
  ]);

  res.json({
    data: providers.map(sanitizeUser),
    meta: { total, page, limit },
  });
});

module.exports = {
  getMe,
  updateMe,
  getProvider,
  searchProviders,
};
