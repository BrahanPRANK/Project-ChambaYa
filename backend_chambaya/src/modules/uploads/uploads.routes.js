const router = require("express").Router();
const controller = require("./uploads.controller");
const { authenticate } = require("../../middlewares/auth");
const { uploadSingleImage } = require("../../services/cloudinary.service");

router.use(authenticate);

router.post("/profile", uploadSingleImage("profiles"), controller.uploadCloudinaryImage);
router.post("/work-posts", uploadSingleImage("work-posts"), controller.uploadCloudinaryImage);
router.post("/provider-posts", uploadSingleImage("provider-posts"), controller.uploadCloudinaryImage);
router.post("/messages", uploadSingleImage("messages"), controller.uploadCloudinaryImage);
router.post("/reports", uploadSingleImage("reports"), controller.uploadCloudinaryImage);
router.post("/verifications", uploadSingleImage("verifications"), controller.uploadCloudinaryImage);

module.exports = router;
