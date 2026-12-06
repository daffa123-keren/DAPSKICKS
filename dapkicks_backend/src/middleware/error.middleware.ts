import type { ErrorRequestHandler, RequestHandler } from "express";
import multer from "multer";

export class ApiError extends Error {
  constructor(
    public readonly statusCode: number,
    message: string,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

export const notFoundHandler: RequestHandler = (_req, res) => {
  res.status(404).json({ success: false, message: "Endpoint tidak ditemukan" });
};

export const errorHandler: ErrorRequestHandler = (error: unknown, _req, res, _next) => {
  if (error instanceof ApiError) {
    res.status(error.statusCode).json({ success: false, message: error.message });
    return;
  }

  if (error instanceof multer.MulterError) {
    const statusCode = error.code === "LIMIT_FILE_SIZE" ? 413 : 400;
    res.status(statusCode).json({
      success: false,
      message: error.code === "LIMIT_FILE_SIZE" ? "Ukuran gambar melebihi batas 5 MB" : "Upload gambar tidak valid",
    });
    return;
  }

  if (error && typeof error === "object" && "type" in error && error.type === "entity.parse.failed") {
    res.status(400).json({ success: false, message: "Format JSON tidak valid" });
    return;
  }

  if (error && typeof error === "object" && "code" in error) {
    const code = error.code;
    if (code === "ER_DUP_ENTRY") {
      res.status(409).json({ success: false, message: "Data sudah digunakan" });
      return;
    }
    if (code === "ER_ROW_IS_REFERENCED_2" || code === "ER_ROW_IS_REFERENCED") {
      res.status(409).json({ success: false, message: "Data masih digunakan oleh transaksi atau data lain" });
      return;
    }
    if (code === "ER_NO_REFERENCED_ROW_2") {
      res.status(409).json({ success: false, message: "Relasi data yang diminta sudah tidak tersedia" });
      return;
    }
    if (
      code === "ER_DATA_TOO_LONG" ||
      code === "ER_WARN_DATA_OUT_OF_RANGE" ||
      code === "ER_TRUNCATED_WRONG_VALUE" ||
      code === "ER_CHECK_CONSTRAINT_VIOLATED"
    ) {
      res.status(422).json({ success: false, message: "Nilai data tidak memenuhi batas yang diizinkan" });
      return;
    }
  }

  console.error("Unhandled API error:", error);
  res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
};
