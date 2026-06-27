const router = require("express").Router();
const controller = require("./workPosts.controller");
const { authenticate, optionalAuth } = require("../../middlewares/auth");
const validate = require("../../middlewares/validate");
const { workPostSchemas } = require("../../utils/validationSchemas");

router.get("/", optionalAuth, validate(workPostSchemas.list), controller.list);
router.get("/me/list", authenticate, controller.listMine);
router.get("/:id", validate(workPostSchemas.idParams), controller.getById);
router.post("/", authenticate, validate(workPostSchemas.create), controller.create);
router.patch("/:id", authenticate, validate(workPostSchemas.update), controller.update);
router.post("/:id/close", authenticate, validate(workPostSchemas.idParams), controller.close);
router.delete("/:id", authenticate, validate(workPostSchemas.idParams), controller.remove);

module.exports = router;
