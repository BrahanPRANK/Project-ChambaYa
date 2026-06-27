const router = require("express").Router();
const controller = require("./providerPosts.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { providerPostSchemas } = require("../../utils/validationSchemas");

router.get("/provider/:providerId", validate(providerPostSchemas.providerParams), controller.listByProvider);
router.get("/me/list", authenticate, controller.listMine);
router.post("/", authenticate, validate(providerPostSchemas.create), controller.create);
router.patch("/:id", authenticate, validate(providerPostSchemas.update), controller.update);
router.delete("/:id", authenticate, validate(providerPostSchemas.idParams), controller.remove);
router.post("/:id/like", authenticate, validate(providerPostSchemas.idParams), controller.toggleLike);
router.post(
  "/:id/comments",
  authenticate,
  validate(providerPostSchemas.comment),
  controller.createComment
);
router.delete(
  "/comments/:commentId",
  authenticate,
  validate(providerPostSchemas.commentParams),
  controller.deleteComment
);

module.exports = router;
