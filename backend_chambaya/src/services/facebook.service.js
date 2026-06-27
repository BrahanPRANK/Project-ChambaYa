const env = require("../config/env");
const ApiError = require("../utils/ApiError");

const graphBaseUrl = "https://graph.facebook.com";

const getJson = async (url) => {
  const response = await fetch(url);
  const payload = await response.json().catch(() => ({}));

  if (!response.ok || payload.error) {
    const message = payload.error?.message || "Facebook request failed";
    throw new ApiError(response.status || 401, message, payload.error);
  }

  return payload;
};

const verifyFacebookAccessToken = async (accessToken) => {
  if (!env.facebookAppId || !env.facebookAppSecret) {
    throw new ApiError(500, "Facebook OAuth is not configured");
  }

  if (!accessToken) {
    throw new ApiError(400, "Facebook accessToken is required");
  }

  const appAccessToken = `${env.facebookAppId}|${env.facebookAppSecret}`;
  const debugUrl = new URL(`${graphBaseUrl}/debug_token`);
  debugUrl.searchParams.set("input_token", accessToken);
  debugUrl.searchParams.set("access_token", appAccessToken);

  const debug = await getJson(debugUrl);
  const data = debug.data || {};

  if (!data.is_valid || data.app_id !== env.facebookAppId) {
    throw new ApiError(401, "Invalid Facebook token");
  }

  const profileUrl = new URL(`${graphBaseUrl}/me`);
  profileUrl.searchParams.set("fields", "id,name,email,picture.type(large)");
  profileUrl.searchParams.set("access_token", accessToken);

  const profile = await getJson(profileUrl);

  if (!profile.id || !profile.name) {
    throw new ApiError(401, "Invalid Facebook profile");
  }

  return {
    facebookId: profile.id,
    email: profile.email || null,
    name: profile.name,
    profilePicture: profile.picture?.data?.url,
    emailVerified: Boolean(profile.email),
  };
};

module.exports = {
  verifyFacebookAccessToken,
};
