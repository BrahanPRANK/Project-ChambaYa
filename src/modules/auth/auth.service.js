const prisma = require("../../config/prisma");
const ApiError = require("../../utils/ApiError");
const { hashPassword, comparePassword } = require("../../utils/password");
const {
  signAccessToken,
  signRefreshToken,
  verifyRefreshToken,
  hashToken,
} = require("../../utils/tokens");

const sanitizeUser = (user) => {
  const { password, ...safeUser } = user;
  return safeUser;
};

const issueTokens = async (user, req) => {
  const accessToken = signAccessToken(user);
  const refreshToken = signRefreshToken(user);

  await prisma.refreshToken.create({
    data: {
      userId: user.id,
      tokenHash: hashToken(refreshToken),
      deviceInfo: req.headers["user-agent"],
      ipAddress: req.ip,
      expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000),
    },
  });

  return { accessToken, refreshToken };
};

const register = async (payload, req) => {
  const existing = await prisma.user.findUnique({ where: { email: payload.email } });

  if (existing) {
    throw new ApiError(409, "Email already registered");
  }

  const user = await prisma.user.create({
    data: {
      email: payload.email.toLowerCase(),
      password: await hashPassword(payload.password),
      name: payload.name,
      isEmailVerified: false,
    },
  });

  const tokens = await issueTokens(user, req);
  return { user: sanitizeUser(user), ...tokens };
};

const login = async (payload, req) => {
  const user = await prisma.user.findUnique({ where: { email: payload.email.toLowerCase() } });

  if (!user || !user.password) {
    throw new ApiError(401, "Invalid credentials");
  }

  const isValid = await comparePassword(payload.password, user.password);

  if (!isValid) {
    throw new ApiError(401, "Invalid credentials");
  }

  await prisma.user.update({
    where: { id: user.id },
    data: { lastLoginAt: new Date() },
  });

  const tokens = await issueTokens(user, req);
  return { user: sanitizeUser(user), ...tokens };
};

const googleLogin = async (payload, req) => {
  if (!payload.googleId || !payload.email || !payload.name) {
    throw new ApiError(400, "googleId, email and name are required");
  }

  const user = await prisma.user.upsert({
    where: { email: payload.email.toLowerCase() },
    update: {
      googleId: payload.googleId,
      name: payload.name,
      profilePicture: payload.profilePicture,
      isEmailVerified: true,
      lastLoginAt: new Date(),
    },
    create: {
      email: payload.email.toLowerCase(),
      googleId: payload.googleId,
      name: payload.name,
      profilePicture: payload.profilePicture,
      isEmailVerified: true,
      lastLoginAt: new Date(),
    },
  });

  const tokens = await issueTokens(user, req);
  return { user: sanitizeUser(user), ...tokens };
};

const refresh = async (refreshToken, req) => {
  if (!refreshToken) {
    throw new ApiError(400, "Refresh token required");
  }

  const payload = verifyRefreshToken(refreshToken);
  const tokenHash = hashToken(refreshToken);

  const storedToken = await prisma.refreshToken.findFirst({
    where: {
      userId: payload.sub,
      tokenHash,
      revokedAt: null,
      expiresAt: { gt: new Date() },
    },
    include: { user: true },
  });

  if (!storedToken) {
    throw new ApiError(401, "Invalid refresh token");
  }

  await prisma.refreshToken.update({
    where: { id: storedToken.id },
    data: { revokedAt: new Date() },
  });

  const tokens = await issueTokens(storedToken.user, req);
  return { user: sanitizeUser(storedToken.user), ...tokens };
};

const logout = async (refreshToken) => {
  if (!refreshToken) return;

  await prisma.refreshToken.updateMany({
    where: {
      tokenHash: hashToken(refreshToken),
      revokedAt: null,
    },
    data: { revokedAt: new Date() },
  });
};

module.exports = {
  register,
  login,
  googleLogin,
  refresh,
  logout,
  sanitizeUser,
};
