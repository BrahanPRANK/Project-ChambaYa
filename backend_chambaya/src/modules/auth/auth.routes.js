const router = require("express").Router();
const controller = require("./auth.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { authSchemas } = require("../../utils/validationSchemas");

router.post("/register", validate(authSchemas.register), controller.register);
router.post("/login", validate(authSchemas.login), controller.login);
router.post("/google", validate(authSchemas.google), controller.googleLogin);
router.post("/facebook", validate(authSchemas.facebook), controller.facebookLogin);
router.post("/refresh", validate(authSchemas.refresh), controller.refresh);
router.post("/logout", validate(authSchemas.logout), controller.logout);
router.get("/me", authenticate, controller.me);
router.post("/verify-email", validate(authSchemas.verifyEmail), controller.verifyEmail);
router.post("/resend-verification", authenticate, controller.resendVerification);
router.post("/forgot-password", validate(authSchemas.forgotPassword), controller.forgotPassword);
router.post("/reset-password", validate(authSchemas.resetPassword), controller.resetPassword);
router.post(
  "/change-password",
  authenticate,
  validate(authSchemas.changePassword),
  controller.changePassword
);

module.exports = router;
