const router = require("express").Router();
const controller = require("./notifications.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { notificationSchemas } = require("../../utils/validationSchemas");

router.use(authenticate);

router.get("/", controller.listMine);
router.post("/devices", validate(notificationSchemas.device), controller.registerDevice);
router.patch("/:id/read", validate(notificationSchemas.idParams), controller.markRead);
router.patch("/read-all", controller.markAllRead);

module.exports = router;
