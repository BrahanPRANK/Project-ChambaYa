const router = require("express").Router();

router.get("/health", (req, res) => {
  res.json({
    status: "ok",
    service: "chambaya-backend",
    timestamp: new Date().toISOString(),
  });
});

router.use("/auth", require("../modules/auth/auth.routes"));
router.use("/users", require("../modules/users/users.routes"));
router.use("/catalog", require("../modules/catalog/catalog.routes"));
router.use("/work-posts", require("../modules/workPosts/workPosts.routes"));
router.use("/provider-posts", require("../modules/providerPosts/providerPosts.routes"));
router.use("/applications", require("../modules/applications/applications.routes"));
router.use("/conversations", require("../modules/conversations/conversations.routes"));
router.use("/deals", require("../modules/deals/deals.routes"));
router.use("/reviews", require("../modules/reviews/reviews.routes"));
router.use("/notifications", require("../modules/notifications/notifications.routes"));
router.use("/reports", require("../modules/reports/reports.routes"));
router.use("/premium", require("../modules/premium/premium.routes"));
router.use("/admin", require("../modules/admin/admin.routes"));
router.use("/uploads", require("../modules/uploads/uploads.routes"));
router.use("/verifications", require("../modules/verifications/verifications.routes"));

module.exports = router;
