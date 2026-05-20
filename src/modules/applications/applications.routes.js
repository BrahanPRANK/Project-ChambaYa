const router = require("express").Router();
const controller = require("./applications.controller");
const { authenticate } = require("../../middlewares/auth");

router.post("/work-posts/:workPostId", authenticate, controller.create);
router.get("/me", authenticate, controller.myApplications);
router.patch("/:id/status", authenticate, controller.updateStatus);

module.exports = router;
