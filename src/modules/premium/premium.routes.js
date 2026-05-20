const router = require("express").Router();
const controller = require("./premium.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");

router.use(authenticate);

router.get("/me", controller.myPremium);
router.post("/payments", controller.createPaymentIntentPlaceholder);
router.post("/activate", requireAdmin(["ADMIN"]), controller.activateManually);

module.exports = router;
