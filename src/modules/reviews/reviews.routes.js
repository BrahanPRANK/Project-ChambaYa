const router = require("express").Router();
const controller = require("./reviews.controller");
const { authenticate } = require("../../middlewares/auth");

router.get("/user/:userId", controller.listForUser);
router.post("/", authenticate, controller.create);

module.exports = router;
