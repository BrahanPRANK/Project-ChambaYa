const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const pick = require("../../utils/pick");
const { expandSearchTerms } = require("../../utils/search");
const { sanitizeUser } = require("../auth/auth.service");
const { deleteCloudinaryAsset } = require("../../services/cloudinary.service");

const extractCloudinaryPublicId = (url) => {
  if (!url) return null;
  const match = url.match(/\/v\d+\/(.+?)\.(jpg|jpeg|png|webp)/);
  return match ? match[1] : null;
};

const userInclude = {
  district: true,
  mainProfession: true,
  adminProfile: true,
  secondaryProfessions: {
    include: { profession: true },
  },
};

const shuffle = (items) => items.sort(() => Math.random() - 0.5);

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

  if (data.profilePicture && req.user.profilePicture) {
    const oldPublicId = extractCloudinaryPublicId(req.user.profilePicture);
    if (oldPublicId) {
      deleteCloudinaryAsset(oldPublicId).catch(() => {});
    }
  }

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
        include: {
          images: { orderBy: { sortOrder: "asc" } },
          comments: {
            where: { status: "ACTIVE" },
            include: { user: { select: { id: true, name: true, profilePicture: true } } },
            orderBy: { createdAt: "desc" },
            take: 10,
          },
          _count: { select: { likes: true, comments: true } },
        },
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

const getPublicProfile = asyncHandler(async (req, res) => {
  const user = await prisma.user.findFirst({
    where: {
      id: req.params.id,
      isActive: true,
      deletedAt: null,
    },
    include: {
      ...userInclude,
      workPosts: {
        where: { status: "ACTIVE" },
        include: {
          district: true,
          images: { orderBy: { sortOrder: "asc" } },
          professions: { include: { profession: true } },
          _count: { select: { applications: true } },
        },
        orderBy: { createdAt: "desc" },
        take: 10,
      },
      providerPosts: {
        where: { status: "ACTIVE" },
        include: {
          images: { orderBy: { sortOrder: "asc" } },
          comments: {
            where: { status: "ACTIVE" },
            include: { user: { select: { id: true, name: true, profilePicture: true } } },
            orderBy: { createdAt: "desc" },
            take: 10,
          },
          _count: { select: { likes: true, comments: true } },
        },
        orderBy: { createdAt: "desc" },
        take: 20,
      },
      receivedReviews: {
        where: { status: "ACTIVE" },
        include: { reviewer: { select: { id: true, name: true, profilePicture: true } } },
        orderBy: { createdAt: "desc" },
        take: 20,
      },
    },
  });

  if (!user) throw new ApiError(404, "User not found");

  res.json({ data: sanitizeUser(user) });
});

const searchProviders = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const search = req.query.search?.trim();
  const searchTerms = expandSearchTerms(search);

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
    ...(searchTerms.length
      ? {
          OR: searchTerms.flatMap((term) => [
            { name: { contains: term, mode: "insensitive" } },
            { description: { contains: term, mode: "insensitive" } },
            { mainProfession: { name: { contains: term, mode: "insensitive" } } },
            {
              secondaryProfessions: {
                some: { profession: { name: { contains: term, mode: "insensitive" } } },
              },
            },
          ]),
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

  const premium = providers.filter((provider) => provider.isPremium);
  const normal = providers.filter((provider) => !provider.isPremium);

  res.json({
    data: [...shuffle(premium), ...shuffle(normal)].map(sanitizeUser),
    meta: { total, page, limit },
  });
});

module.exports = {
  getMe,
  updateMe,
  getPublicProfile,
  getProvider,
  searchProviders,
};
