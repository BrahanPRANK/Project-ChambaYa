const router = require("express").Router();
const controller = require("./premium.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { premiumSchemas } = require("../../utils/validationSchemas");

router.get("/success", controller.stripeSuccess);
router.get("/cancel", controller.stripeCancel);

router.use(authenticate);

router.get("/me", controller.myPremium);
router.post("/sync", controller.syncMyPremium);
router.post("/checkout", validate(premiumSchemas.checkout), controller.createPaymentIntentPlaceholder);
router.post("/payments", validate(premiumSchemas.checkout), controller.createPaymentIntentPlaceholder);
router.post("/activate", requireAdmin(["ADMIN"]), validate(premiumSchemas.activate), controller.activateManually);

module.exports = router;
