const asyncHandler = require("../../utils/asyncHandler");

const uploadCloudinaryImage = asyncHandler(async (req, res) => {
  res.status(201).json({
    data: {
      imageUrl: req.file.path,
      secureUrl: req.file.path,
      cloudinaryPublicId: req.file.filename,
      originalName: req.file.originalname,
      mimetype: req.file.mimetype,
      size: req.file.size,
    },
  });
});

module.exports = {
  uploadCloudinaryImage,
};
