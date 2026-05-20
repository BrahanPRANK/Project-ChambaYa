const router = require("express").Router();
const controller = require("./catalog.controller");
const { authenticate, requireAdmin } = require("../../middlewares/auth");

router.get("/districts", controller.listDistricts);
router.post("/districts", authenticate, requireAdmin(["ADMIN"]), controller.createDistrict);
router.get("/professions", controller.listProfessions);
router.post("/professions", authenticate, requireAdmin(["ADMIN"]), controller.createProfession);

module.exports = router;
