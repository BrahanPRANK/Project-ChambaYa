const router = require("express").Router();
const controller = require("./users.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { userSchemas } = require("../../utils/validationSchemas");

router.get("/me", authenticate, controller.getMe);
router.patch("/me", authenticate, validate(userSchemas.updateMe), controller.updateMe);
router.get("/providers", validate(userSchemas.providerSearch), controller.searchProviders);
router.get("/providers/:id", validate(userSchemas.providerParams), controller.getProvider);
router.get("/:id", validate(userSchemas.providerParams), controller.getPublicProfile);

module.exports = router;
