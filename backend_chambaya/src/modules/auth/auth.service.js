const prisma = require("../../config/prisma");
const crypto = require("crypto");
const ApiError = require("../../utils/ApiError");
const { hashPassword, comparePassword } = require("../../utils/password");
const {
  signAccessToken,
  signRefreshToken,
  verifyRefreshToken,
  hashToken,
} = require("../../utils/tokens");
const { verifyGoogleIdToken } = require("../../services/google.service");
const { verifyFacebookAccessToken } = require("../../services/facebook.service");
const {
  sendWelcomeEmail,
  sendEmailVerificationEmail,
  sendPasswordResetEmail,
} = require("../../services/email.service");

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

const createPlainToken = () => crypto.randomBytes(32).toString("hex");

const isSyntheticFacebookEmail = (email) =>
  typeof email === "string" && email.endsWith("@facebook.chambaya.local");

const makeFacebookEmail = (facebookId) => `facebook_${facebookId}@facebook.chambaya.local`;

const createEmailVerificationToken = async (user) => {
  const token = createPlainToken();

  await prisma.emailVerificationToken.create({
    data: {
      userId: user.id,
      tokenHash: hashToken(token),
      expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000),
    },
  });

  return token;
};

const createPasswordResetToken = async (user) => {
  const token = createPlainToken();

  await prisma.passwordResetToken.create({
    data: {
      userId: user.id,
      tokenHash: hashToken(token),
      expiresAt: new Date(Date.now() + 60 * 60 * 1000),
    },
  });

  return token;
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

  sendWelcomeEmail(user).catch((error) => console.warn("[email] welcome failed", error.message));
  createEmailVerificationToken(user)
    .then((token) => sendEmailVerificationEmail(user, token))
    .catch((error) => console.warn("[email] verification failed", error.message));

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
  const googleUser = payload.idToken
    ? await verifyGoogleIdToken(payload.idToken)
    : {
        googleId: payload.googleId,
        email: payload.email,
        name: payload.name,
        profilePicture: payload.profilePicture,
        emailVerified: true,
      };

  if (!googleUser.googleId || !googleUser.email || !googleUser.name) {
    throw new ApiError(400, "idToken or googleId/email/name are required");
  }

  const existing = await prisma.user.findUnique({
    where: { email: googleUser.email.toLowerCase() },
  });

  const user = existing
    ? await prisma.user.update({
        where: { id: existing.id },
        data: {
          googleId: existing.googleId || googleUser.googleId,
          name: existing.name || googleUser.name,
          profilePicture: existing.profilePicture || googleUser.profilePicture,
          isEmailVerified: existing.isEmailVerified || googleUser.emailVerified,
          lastLoginAt: new Date(),
        },
      })
    : await prisma.user.create({
        data: {
          email: googleUser.email.toLowerCase(),
          googleId: googleUser.googleId,
          name: googleUser.name,
          profilePicture: googleUser.profilePicture,
          isEmailVerified: googleUser.emailVerified,
          lastLoginAt: new Date(),
        },
      });

  if (!existing) {
    sendWelcomeEmail(user).catch((error) => console.warn("[email] welcome failed", error.message));
  }

  const tokens = await issueTokens(user, req);
  return { user: sanitizeUser(user), ...tokens };
};

const facebookLogin = async (payload, req) => {
  const facebookUser = await verifyFacebookAccessToken(payload.accessToken);
  const facebookEmail = facebookUser.email?.toLowerCase() || null;
  const emailForCreate = facebookEmail || makeFacebookEmail(facebookUser.facebookId);

  const existing = await prisma.user.findFirst({
    where: {
      OR: [
        { facebookId: facebookUser.facebookId },
        ...(facebookEmail ? [{ email: facebookEmail }] : []),
      ],
    },
  });

  const user = existing
    ? await prisma.user.update({
        where: { id: existing.id },
        data: {
          facebookId: existing.facebookId || facebookUser.facebookId,
          name: existing.name || facebookUser.name,
          profilePicture: existing.profilePicture || facebookUser.profilePicture,
          isEmailVerified: existing.isEmailVerified || facebookUser.emailVerified,
          lastLoginAt: new Date(),
        },
      })
    : await prisma.user.create({
        data: {
          email: emailForCreate,
          facebookId: facebookUser.facebookId,
          name: facebookUser.name,
          profilePicture: facebookUser.profilePicture,
          isEmailVerified: facebookUser.emailVerified,
          lastLoginAt: new Date(),
        },
      });

  if (!existing) {
    if (!isSyntheticFacebookEmail(user.email)) {
      sendWelcomeEmail(user).catch((error) => console.warn("[email] welcome failed", error.message));
    }
  }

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

const resendVerification = async (user) => {
  if (user.isEmailVerified) {
    throw new ApiError(400, "Email is already verified");
  }

  const token = await createEmailVerificationToken(user);
  await sendEmailVerificationEmail(user, token);
};

const verifyEmail = async (token) => {
  const tokenHash = hashToken(token);

  const stored = await prisma.emailVerificationToken.findFirst({
    where: {
      tokenHash,
      usedAt: null,
      expiresAt: { gt: new Date() },
    },
    include: { user: true },
  });

  if (!stored) {
    throw new ApiError(400, "Invalid or expired verification token");
  }

  await prisma.$transaction([
    prisma.user.update({
      where: { id: stored.userId },
      data: { isEmailVerified: true },
    }),
    prisma.emailVerificationToken.update({
      where: { id: stored.id },
      data: { usedAt: new Date() },
    }),
  ]);
};

const forgotPassword = async (email) => {
  const user = await prisma.user.findUnique({ where: { email: email.toLowerCase() } });

  if (!user || !user.password) return;

  const token = await createPasswordResetToken(user);
  await sendPasswordResetEmail(user, token);
};

const resetPassword = async ({ token, password }) => {
  const stored = await prisma.passwordResetToken.findFirst({
    where: {
      tokenHash: hashToken(token),
      usedAt: null,
      expiresAt: { gt: new Date() },
    },
  });

  if (!stored) {
    throw new ApiError(400, "Invalid or expired password reset token");
  }

  await prisma.$transaction([
    prisma.user.update({
      where: { id: stored.userId },
      data: { password: await hashPassword(password) },
    }),
    prisma.passwordResetToken.update({
      where: { id: stored.id },
      data: { usedAt: new Date() },
    }),
    prisma.refreshToken.updateMany({
      where: { userId: stored.userId, revokedAt: null },
      data: { revokedAt: new Date() },
    }),
  ]);
};

const changePassword = async ({ user, currentPassword, newPassword }) => {
  const freshUser = await prisma.user.findUnique({ where: { id: user.id } });

  if (!freshUser?.password) {
    throw new ApiError(400, "This account does not have a password");
  }

  const isValid = await comparePassword(currentPassword, freshUser.password);

  if (!isValid) {
    throw new ApiError(401, "Current password is incorrect");
  }

  await prisma.user.update({
    where: { id: user.id },
    data: { password: await hashPassword(newPassword) },
  });
};

module.exports = {
  register,
  login,
  googleLogin,
  facebookLogin,
  refresh,
  logout,
  resendVerification,
  verifyEmail,
  forgotPassword,
  resetPassword,
  changePassword,
  sanitizeUser,
};
