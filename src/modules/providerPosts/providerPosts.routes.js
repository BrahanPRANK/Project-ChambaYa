const router = require("express").Router();
const controller = require("./providerPosts.controller");
const { authenticate } = require("../../middlewares/auth");

router.get("/provider/:providerId", controller.listByProvider);
router.post("/", authenticate, controller.create);
router.patch("/:id", authenticate, controller.update);
router.delete("/:id", authenticate, controller.remove);
router.post("/:id/like", authenticate, controller.toggleLike);
router.post("/:id/comments", authenticate, controller.createComment);
router.delete("/comments/:commentId", authenticate, controller.deleteComment);

module.exports = router;
