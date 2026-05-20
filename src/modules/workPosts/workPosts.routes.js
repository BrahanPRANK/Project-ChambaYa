const router = require("express").Router();
const controller = require("./workPosts.controller");
const { authenticate } = require("../../middlewares/auth");

router.get("/", controller.list);
router.get("/:id", controller.getById);
router.post("/", authenticate, controller.create);
router.patch("/:id", authenticate, controller.update);
router.post("/:id/close", authenticate, controller.close);
router.delete("/:id", authenticate, controller.remove);

module.exports = router;
