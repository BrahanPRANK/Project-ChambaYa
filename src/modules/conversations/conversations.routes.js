const router = require("express").Router();
const controller = require("./conversations.controller");
const { authenticate } = require("../../middlewares/auth");

router.use(authenticate);

router.get("/", controller.listMine);
router.post("/direct", controller.startDirect);
router.post("/application", controller.startFromApplication);
router.get("/:id/messages", controller.listMessages);
router.post("/:id/messages", controller.sendMessage);
router.patch("/:id/messages/:messageId", controller.updateMessage);
router.delete("/:id/messages/:messageId", controller.deleteMessage);

module.exports = router;
