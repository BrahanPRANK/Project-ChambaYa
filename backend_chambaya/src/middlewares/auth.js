const prisma = require("../config/prisma");
const ApiError = require("../utils/ApiError");
const asyncHandler = require("../utils/asyncHandler");
const { verifyAccessToken } = require("../utils/tokens");

const authenticate = asyncHandler(async (req, res, next) => {
  const header = req.headers.authorization;

  if (!header || !header.startsWith("Bearer ")) {
    throw new ApiError(401, "Authentication token required");
  }

  const token = header.slice("Bearer ".length);
  const payload = verifyAccessToken(token);

  const user = await prisma.user.findFirst({
    where: {
      id: payload.sub,
      isActive: true,
      deletedAt: null,
    },
    include: {
      adminProfile: true,
    },
  });

  if (!user) {
    throw new ApiError(401, "User not found or inactive");
  }

  req.user = user;
  next();
});

const optionalAuth = asyncHandler(async (req, res, next) => {
  const header = req.headers.authorization;

  if (!header || !header.startsWith("Bearer ")) {
    return next();
  }

  const token = header.slice("Bearer ".length);
  const payload = verifyAccessToken(token);
  req.user = await prisma.user.findUnique({ where: { id: payload.sub } });
  next();
});

const requireAdmin = (roles = ["ADMIN", "MODERATOR"]) => (req, res, next) => {
  if (!req.user?.adminProfile?.isActive || !roles.includes(req.user.adminProfile.role)) {
    return next(new ApiError(403, "Admin permissions required"));
  }

  next();
};

const requireProvider = (req, res, next) => {
  if (!req.user?.mainProfessionId) {
    return next(new ApiError(403, "Provider profile required"));
  }

  next();
};

module.exports = {
  authenticate,
  optionalAuth,
  requireAdmin,
  requireProvider,
};
