const { OAuth2Client } = require("google-auth-library");
const env = require("../config/env");
const ApiError = require("../utils/ApiError");

const client = env.googleClientId ? new OAuth2Client(env.googleClientId) : null;

const verifyGoogleIdToken = async (idToken) => {
  if (!client) {
    throw new ApiError(500, "Google OAuth is not configured");
  }

  if (!idToken) {
    throw new ApiError(400, "Google idToken is required");
  }

  const ticket = await client.verifyIdToken({
    idToken,
    audience: env.googleClientId,
  });

  const payload = ticket.getPayload();

  if (!payload?.sub || !payload.email) {
    throw new ApiError(401, "Invalid Google token");
  }

  return {
    googleId: payload.sub,
    email: payload.email,
    name: payload.name || payload.email.split("@")[0],
    profilePicture: payload.picture,
    emailVerified: Boolean(payload.email_verified),
  };
};

module.exports = {
  verifyGoogleIdToken,
};
