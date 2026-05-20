const router = require("express").Router();
const controller = require("./users.controller");
const { authenticate } = require("../../middlewares/auth");

router.get("/me", authenticate, controller.getMe);
router.patch("/me", authenticate, controller.updateMe);
router.get("/providers", controller.searchProviders);
router.get("/providers/:id", controller.getProvider);

module.exports = router;
