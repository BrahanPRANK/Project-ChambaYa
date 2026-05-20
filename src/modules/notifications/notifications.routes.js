const router = require("express").Router();
const controller = require("./notifications.controller");
const { authenticate } = require("../../middlewares/auth");

router.use(authenticate);

router.get("/", controller.listMine);
router.post("/devices", controller.registerDevice);
router.patch("/:id/read", controller.markRead);
router.patch("/read-all", controller.markAllRead);

module.exports = router;
