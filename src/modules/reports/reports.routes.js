const router = require("express").Router();
const controller = require("./reports.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");

router.post("/", authenticate, controller.create);
router.get("/", authenticate, requireAdmin(), controller.list);
router.patch("/:id/review", authenticate, requireAdmin(), controller.review);

module.exports = router;
