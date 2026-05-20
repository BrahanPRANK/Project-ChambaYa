const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const pick = require("../../utils/pick");

const include = {
  client: {
    select: {
      id: true,
      name: true,
      profilePicture: true,
    },
  },
  district: true,
  images: { orderBy: { sortOrder: "asc" } },
  professions: { include: { profession: true } },
  _count: { select: { applications: true } },
};

const list = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);
  const search = req.query.search?.trim();

  const where = {
    status: req.query.status || "ACTIVE",
    ...(req.query.districtId ? { districtId: req.query.districtId } : {}),
    ...(req.query.professionId
      ? { professions: { some: { professionId: req.query.professionId } } }
      : {}),
    ...(search
      ? {
          OR: [
            { title: { contains: search, mode: "insensitive" } },
            { description: { contains: search, mode: "insensitive" } },
            {
              professions: {
                some: { profession: { name: { contains: search, mode: "insensitive" } } },
              },
            },
          ],
        }
      : {}),
  };

  const [total, posts] = await Promise.all([
    prisma.workPost.count({ where }),
    prisma.workPost.findMany({
      where,
      include,
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: posts, meta: { total, page, limit } });
});

const getById = asyncHandler(async (req, res) => {
  const post = await prisma.workPost.findUnique({
    where: { id: req.params.id },
    include: {
      ...include,
      applications: {
        include: {
          provider: {
            select: {
              id: true,
              name: true,
              profilePicture: true,
              mainProfession: true,
              district: true,
            },
          },
        },
      },
    },
  });

  if (!post || post.status === "DELETED") {
    throw new ApiError(404, "Work post not found");
  }

  res.json({ data: post });
});

const create = asyncHandler(async (req, res) => {
  const professionIds = Array.isArray(req.body.professionIds) ? req.body.professionIds : [];
  const images = Array.isArray(req.body.images) ? req.body.images : [];

  const post = await prisma.workPost.create({
    data: {
      clientId: req.user.id,
      ...pick(req.body, ["title", "description", "budget", "urgency", "districtId"]),
      professions: {
        create: professionIds.map((professionId) => ({ professionId })),
      },
      images: {
        create: images.map((image, index) => ({
          imageUrl: image.imageUrl || image.url,
          cloudinaryPublicId: image.cloudinaryPublicId,
          sortOrder: image.sortOrder ?? index,
        })),
      },
    },
    include,
  });

  res.status(201).json({ data: post });
});

const update = asyncHandler(async (req, res) => {
  const post = await prisma.workPost.findUnique({ where: { id: req.params.id } });

  if (!post || post.status === "DELETED") throw new ApiError(404, "Work post not found");
  if (post.clientId !== req.user.id) throw new ApiError(403, "Only owner can update this post");

  const updated = await prisma.workPost.update({
    where: { id: post.id },
    data: pick(req.body, ["title", "description", "budget", "urgency", "districtId"]),
    include,
  });

  res.json({ data: updated });
});

const close = asyncHandler(async (req, res) => {
  const post = await prisma.workPost.findUnique({ where: { id: req.params.id } });

  if (!post || post.status === "DELETED") throw new ApiError(404, "Work post not found");
  if (post.clientId !== req.user.id) throw new ApiError(403, "Only owner can close this post");

  const updated = await prisma.workPost.update({
    where: { id: post.id },
    data: { status: "CLOSED", closedAt: new Date() },
    include,
  });

  res.json({ data: updated });
});

const remove = asyncHandler(async (req, res) => {
  const post = await prisma.workPost.findUnique({ where: { id: req.params.id } });

  if (!post || post.status === "DELETED") throw new ApiError(404, "Work post not found");
  if (post.clientId !== req.user.id) throw new ApiError(403, "Only owner can delete this post");

  await prisma.workPost.update({
    where: { id: post.id },
    data: { status: "DELETED", deletedAt: new Date() },
  });

  res.status(204).send();
});

module.exports = {
  list,
  getById,
  create,
  update,
  close,
  remove,
};
