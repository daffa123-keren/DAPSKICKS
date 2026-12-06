import multer from "multer";
import { ApiError } from "./error.middleware";

const allowedTypes = new Set(["image/jpeg", "image/png", "image/webp"]);

export const productImageUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024, files: 1 },
  fileFilter: (_req, file, callback) => {
    if (!allowedTypes.has(file.mimetype)) {
      callback(new ApiError(422, "Format gambar harus JPEG, PNG, atau WebP"));
      return;
    }
    callback(null, true);
  },
});

export const validateImageSignature = (buffer: Buffer, mimeType: string): void => {
  const isJpeg = mimeType === "image/jpeg" && buffer.length >= 3 &&
    buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff;
  const isPng = mimeType === "image/png" && buffer.length >= 8 &&
    buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  const isWebp = mimeType === "image/webp" && buffer.length >= 12 &&
    buffer.toString("ascii", 0, 4) === "RIFF" && buffer.toString("ascii", 8, 12) === "WEBP";

  if (!isJpeg && !isPng && !isWebp) {
    throw new ApiError(422, "Isi file tidak sesuai dengan format gambar yang diizinkan");
  }
};