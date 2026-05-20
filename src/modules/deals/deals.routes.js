const router = require("express").Router();
const controller = require("./deals.controller");
const { authenticate } = require("../../middlewares/auth");

router.use(authenticate);

router.get("/", controller.listMine);
router.post("/", controller.create);
router.post("/:id/accept", controller.accept);
router.post("/:id/finish", controller.finish);
router.post("/:id/cancel", controller.cancel);

module.exports = router;
