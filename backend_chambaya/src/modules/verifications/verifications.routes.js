const router = require("express").Router();
const controller = require("./verifications.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { verificationSchemas } = require("../../utils/validationSchemas");

router.use(authenticate);

router.post("/", validate(verificationSchemas.create), controller.create);
router.get("/me", controller.mine);
router.get("/admin/pending", requireAdmin(["ADMIN"]), controller.listPending);
router.patch(
  "/admin/:id/review",
  requireAdmin(["ADMIN"]),
  validate(verificationSchemas.review),
  controller.review
);

module.exports = router;
