const router = require("express").Router();
const controller = require("./conversations.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { conversationSchemas } = require("../../utils/validationSchemas");

router.use(authenticate);

router.get("/", controller.listMine);
router.post("/direct", validate(conversationSchemas.direct), controller.startDirect);
router.post("/application", validate(conversationSchemas.application), controller.startFromApplication);
router.get("/:id/messages", validate(conversationSchemas.listMessages), controller.listMessages);
router.post("/:id/messages", validate(conversationSchemas.sendMessage), controller.sendMessage);
router.patch("/:id/mute", controller.toggleMute);
router.patch("/:id/archive", controller.toggleArchive);
router.patch(
  "/:id/messages/:messageId",
  validate(conversationSchemas.updateMessage),
  controller.updateMessage
);
router.delete(
  "/:id/messages/:messageId",
  validate(conversationSchemas.messageParams),
  controller.deleteMessage
);

module.exports = router;
