const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const asyncHandler = require("../../utils/asyncHandler");
const { getPagination } = require("../../utils/pagination");
const { deleteCloudinaryAsset } = require("../../services/cloudinary.service");

const include = {
  provider: {
    select: {
      id: true,
      name: true,
      profilePicture: true,
      mainProfession: true,
    },
  },
  images: { orderBy: { sortOrder: "asc" } },
  comments: {
    where: { status: "ACTIVE" },
    include: { user: { select: { id: true, name: true, profilePicture: true } } },
    orderBy: { createdAt: "desc" },
    take: 10,
  },
  _count: { select: { likes: true, comments: true } },
};

const findPostWithStats = (id) =>
  prisma.providerPost.findFirst({
    where: { id, status: "ACTIVE" },
    include,
  });

const listByProvider = asyncHandler(async (req, res) => {
  const { skip, take, page, limit } = getPagination(req.query);

  const where = {
    providerId: req.params.providerId,
    status: "ACTIVE",
  };

  const [total, posts] = await Promise.all([
    prisma.providerPost.count({ where }),
    prisma.providerPost.findMany({
      where,
      include,
      orderBy: { createdAt: "desc" },
      skip,
      take,
    }),
  ]);

  res.json({ data: posts, meta: { total, page, limit } });
});

const listMine = asyncHandler(async (req, res) => {
  const posts = await prisma.providerPost.findMany({
    where: { providerId: req.user.id, status: "ACTIVE" },
    include,
    orderBy: { createdAt: "desc" },
  });

  res.json({ data: posts });
});

const create = asyncHandler(async (req, res) => {
  if (!req.user.mainProfessionId) {
    throw new ApiError(403, "Only providers can create provider posts");
  }

  const images = Array.isArray(req.body.images) ? req.body.images.slice(0, 5) : [];

  const post = await prisma.providerPost.create({
    data: {
      providerId: req.user.id,
      description: req.body.description,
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
  const post = await prisma.providerPost.findUnique({ where: { id: req.params.id } });

  if (!post || post.status === "DELETED") throw new ApiError(404, "Provider post not found");
  if (post.providerId !== req.user.id) throw new ApiError(403, "Only owner can update this post");

  const updated = await prisma.providerPost.update({
    where: { id: post.id },
    data: { description: req.body.description },
    include,
  });

  res.json({ data: updated });
});

const remove = asyncHandler(async (req, res) => {
  const post = await prisma.providerPost.findUnique({
    where: { id: req.params.id },
    include: { images: true },
  });

  if (!post || post.status === "DELETED") throw new ApiError(404, "Provider post not found");
  if (post.providerId !== req.user.id) throw new ApiError(403, "Only owner can delete this post");

  for (const image of post.images) {
    if (image.cloudinaryPublicId) {
      deleteCloudinaryAsset(image.cloudinaryPublicId).catch(() => {});
    }
  }

  await prisma.providerPost.update({
    where: { id: post.id },
    data: { status: "DELETED", deletedAt: new Date() },
  });

  res.status(204).send();
});

const toggleLike = asyncHandler(async (req, res) => {
  const post = await prisma.providerPost.findFirst({
    where: { id: req.params.id, status: "ACTIVE" },
  });

  if (!post) throw new ApiError(404, "Provider post not found");

  const existing = await prisma.providerPostLike.findUnique({
    where: {
      userId_providerPostId: {
        userId: req.user.id,
        providerPostId: post.id,
      },
    },
  });

  if (existing) {
    await prisma.providerPostLike.delete({ where: { id: existing.id } });
    const updated = await findPostWithStats(post.id);
    return res.json({ data: updated, liked: false });
  }

  await prisma.providerPostLike.create({
    data: {
      userId: req.user.id,
      providerPostId: post.id,
    },
  });

  const updated = await findPostWithStats(post.id);
  res.status(201).json({ data: updated, liked: true });
});

const createComment = asyncHandler(async (req, res) => {
  const post = await prisma.providerPost.findFirst({
    where: { id: req.params.id, status: "ACTIVE" },
  });

  if (!post) throw new ApiError(404, "Provider post not found");

  const comment = await prisma.providerPostComment.create({
    data: {
      userId: req.user.id,
      providerPostId: post.id,
      content: req.body.content,
    },
    include: {
      user: { select: { id: true, name: true, profilePicture: true } },
    },
  });

  const updated = await findPostWithStats(post.id);

  res.status(201).json({ data: updated, comment });
});

const deleteComment = asyncHandler(async (req, res) => {
  const comment = await prisma.providerPostComment.findUnique({
    where: { id: req.params.commentId },
    include: { providerPost: true },
  });

  if (!comment || comment.status === "DELETED") throw new ApiError(404, "Comment not found");

  const isOwner = comment.userId === req.user.id;
  const isPostOwner = comment.providerPost.providerId === req.user.id;

  if (!isOwner && !isPostOwner) throw new ApiError(403, "No permission to delete this comment");

  await prisma.providerPostComment.update({
    where: { id: comment.id },
    data: { status: "DELETED", deletedAt: new Date() },
  });

  res.status(204).send();
});

module.exports = {
  listByProvider,
  listMine,
  create,
  update,
  remove,
  toggleLike,
  createComment,
  deleteComment,
};
