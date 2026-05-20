const router = require("express").Router();
const controller = require("./admin.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");

router.use(authenticate, requireAdmin(["ADMIN"]));

router.post("/admins", controller.createAdmin);
router.get("/users", controller.listUsers);
router.patch("/users/:id/active", controller.setUserActive);
router.get("/audit-logs", controller.listAuditLogs);

module.exports = router;
