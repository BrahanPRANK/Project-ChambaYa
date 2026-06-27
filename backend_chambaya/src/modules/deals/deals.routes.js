const router = require("express").Router();
const controller = require("./deals.controller");
const { authenticate } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { dealSchemas } = require("../../utils/validationSchemas");

router.use(authenticate);

router.get("/", controller.listMine);
router.post("/", validate(dealSchemas.create), controller.create);
router.post("/:id/accept", validate(dealSchemas.idParams), controller.accept);
router.post("/:id/finish", validate(dealSchemas.idParams), controller.finish);
router.post("/:id/cancel", validate(dealSchemas.idParams), controller.cancel);

module.exports = router;
