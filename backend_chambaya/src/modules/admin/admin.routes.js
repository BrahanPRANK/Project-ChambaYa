const router = require("express").Router();
const controller = require("./admin.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");

router.use(authenticate, requireAdmin(["ADMIN"]));

router.post("/admins", controller.createAdmin);
router.get("/stats", controller.dashboardStats);
router.get("/users", controller.listUsers);
router.patch("/users/:id/active", controller.setUserActive);
router.get("/work-posts", controller.listWorkPosts);
router.patch("/work-posts/:id/status", controller.setWorkPostStatus);
router.get("/provider-posts", controller.listProviderPosts);
router.patch("/provider-posts/:id/status", controller.setProviderPostStatus);
router.get("/comments", controller.listComments);
router.patch("/comments/:id/status", controller.setCommentStatus);
router.get("/audit-logs", controller.listAuditLogs);
router.patch("/reviews/:id/status", controller.setReviewStatus);

module.exports = router;
