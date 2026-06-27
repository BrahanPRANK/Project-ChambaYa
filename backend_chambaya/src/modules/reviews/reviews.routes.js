const router = require("express").Router();
const controller = require("./reviews.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { reviewSchemas } = require("../../utils/validationSchemas");

router.get("/user/:userId", validate(reviewSchemas.listForUser), controller.listForUser);
router.post("/", authenticate, validate(reviewSchemas.create), controller.create);

module.exports = router;
