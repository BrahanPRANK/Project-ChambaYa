const router = require("express").Router();
const controller = require("./reports.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { reportSchemas } = require("../../utils/validationSchemas");

router.post("/", authenticate, validate(reportSchemas.create), controller.create);
router.get("/", authenticate, requireAdmin(), controller.list);
router.patch("/:id/review", authenticate, requireAdmin(), validate(reportSchemas.review), controller.review);

module.exports = router;
