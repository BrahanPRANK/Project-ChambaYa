const router = require("express").Router();
const controller = require("./applications.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { applicationSchemas } = require("../../utils/validationSchemas");

router.post("/work-posts/:workPostId", authenticate, validate(applicationSchemas.create), controller.create);
router.get("/me", authenticate, controller.myApplications);
router.patch("/:id/status", authenticate, validate(applicationSchemas.status), controller.updateStatus);

module.exports = router;
