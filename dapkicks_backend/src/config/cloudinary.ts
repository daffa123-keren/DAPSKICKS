import { v2 as cloudinary } from "cloudinary";
import dotenv from "dotenv";
import { Readable } from "node:stream";
import { ApiError } from "../middleware/error.middleware";

dotenv.config();

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

export interface UploadedImage {
  url: string;
  publicId: string;
}

export interface ProductImageStorage {
  upload(buffer: Buffer): Promise<UploadedImage>;
  delete(publicId: string): Promise<void>;
}

const ensureConfigured = (): void => {
  if (
    !process.env.CLOUDINARY_CLOUD_NAME ||
    !process.env.CLOUDINARY_API_KEY ||
    !process.env.CLOUDINARY_API_SECRET
  ) {
    throw new ApiError(503, "Layanan penyimpanan gambar belum dikonfigurasi");
  }
};

export const uploadProductImage = async (buffer: Buffer): Promise<UploadedImage> => {
  ensureConfigured();
  return new Promise((resolve, reject) => {
    const upload = cloudinary.uploader.upload_stream(
      { folder: "dapkicks/products", resource_type: "image" },
      (error, result) => {
        if (error || !result) {
          reject(new ApiError(502, "Gagal mengunggah gambar produk"));
          return;
        }
        resolve({ url: result.secure_url, publicId: result.public_id });
      },
    );
    Readable.from([buffer]).pipe(upload);
  });
};

export const deleteProductImage = async (publicId: string): Promise<void> => {
  ensureConfigured();
  try {
    const result = await cloudinary.uploader.destroy(publicId, { resource_type: "image" });
    if (result.result !== "ok" && result.result !== "not found") {
      throw new Error("Cloudinary did not confirm image deletion");
    }
  } catch {
    throw new ApiError(502, "Gagal menghapus gambar dari penyimpanan");
  }
};

export const productImageStorage: ProductImageStorage = {
  upload: uploadProductImage,
  delete: deleteProductImage,
};

export default cloudinary;