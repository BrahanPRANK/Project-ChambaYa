const cloudinary = require("cloudinary").v2;
const { CloudinaryStorage } = require("multer-storage-cloudinary");
const multer = require("multer");
const path = require("path");
const env = require("../config/env");
const ApiError = require("../utils/ApiError");

const configured =
  env.cloudinaryCloudName && env.cloudinaryApiKey && env.cloudinaryApiSecret;

if (configured) {
  cloudinary.config({
    cloud_name: env.cloudinaryCloudName,
    api_key: env.cloudinaryApiKey,
    api_secret: env.cloudinaryApiSecret,
  });
}

const assertCloudinaryConfigured = () => {
  if (!configured) throw new ApiError(500, "Cloudinary is not configured");
};

const createUploader = (folder) => {
  assertCloudinaryConfigured();

  const storage = new CloudinaryStorage({
    cloudinary,
    params: async (req, file) => ({
      folder: `chambaya/${folder}`,
      allowed_formats: ["jpg", "jpeg", "png", "webp"],
      transformation: [{ quality: "auto", fetch_format: "auto" }],
    }),
  });

  return multer({
    storage,
    limits: { fileSize: 5 * 1024 * 1024 },
    fileFilter: (req, file, cb) => {
      const extension = path.extname(file.originalname || "").toLowerCase().replace(".", "");
      const allowedExtensions = ["jpg", "jpeg", "png", "webp"];
      const hasImageMime = file.mimetype?.startsWith("image/");
      const hasAllowedExtension = allowedExtensions.includes(extension);

      if (!hasImageMime && !hasAllowedExtension) {
        return cb(new ApiError(400, "Only image uploads are allowed"));
      }

      return cb(null, true);
    },
  });
};

const uploadSingleImage = (folder, fieldName = "image") => (req, res, next) => {
  try {
    return createUploader(folder).single(fieldName)(req, res, next);
  } catch (error) {
    return next(error);
  }
};

const deleteCloudinaryAsset = async (publicId) => {
  if (!publicId) return null;
  assertCloudinaryConfigured();
  return cloudinary.uploader.destroy(publicId);
};

module.exports = {
  cloudinary,
  createUploader,
  uploadSingleImage,
  deleteCloudinaryAsset,
};
