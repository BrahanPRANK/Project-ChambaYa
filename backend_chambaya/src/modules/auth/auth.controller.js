const asyncHandler = require("../../utils/asyncHandler");
const authService = require("./auth.service");

const register = asyncHandler(async (req, res) => {
  const result = await authService.register(req.body, req);
  res.status(201).json(result);
});

const login = asyncHandler(async (req, res) => {
  const result = await authService.login(req.body, req);
  res.json(result);
});

const googleLogin = asyncHandler(async (req, res) => {
  const result = await authService.googleLogin(req.body, req);
  res.json(result);
});

const facebookLogin = asyncHandler(async (req, res) => {
  const result = await authService.facebookLogin(req.body, req);
  res.json(result);
});

const refresh = asyncHandler(async (req, res) => {
  const result = await authService.refresh(req.body.refreshToken, req);
  res.json(result);
});

const logout = asyncHandler(async (req, res) => {
  await authService.logout(req.body.refreshToken);
  res.status(204).send();
});

const me = asyncHandler(async (req, res) => {
  res.json({ user: authService.sanitizeUser(req.user) });
});

const resendVerification = asyncHandler(async (req, res) => {
  await authService.resendVerification(req.user);
  res.status(204).send();
});

const verifyEmail = asyncHandler(async (req, res) => {
  await authService.verifyEmail(req.body.token);
  res.status(204).send();
});

const forgotPassword = asyncHandler(async (req, res) => {
  await authService.forgotPassword(req.body.email);
  res.status(204).send();
});

const resetPassword = asyncHandler(async (req, res) => {
  await authService.resetPassword(req.body);
  res.status(204).send();
});

const changePassword = asyncHandler(async (req, res) => {
  await authService.changePassword({
    user: req.user,
    currentPassword: req.body.currentPassword,
    newPassword: req.body.newPassword,
  });
  res.status(204).send();
});

module.exports = {
  register,
  login,
  googleLogin,
  facebookLogin,
  refresh,
  logout,
  me,
  resendVerification,
  verifyEmail,
  forgotPassword,
  resetPassword,
  changePassword,
};
