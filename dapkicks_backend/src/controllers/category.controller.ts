import type { RequestHandler } from "express";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import database from "../config/database";
import { ApiError } from "../middleware/error.middleware";

interface CategoryRow extends RowDataPacket {
  id: number;
  name: string;
  description: string | null;
  created_at: Date;
  updated_at: Date;
}

const parseId = (value: string | string[]): number => {
  if (typeof value !== "string") {
    throw new ApiError(422, "ID kategori tidak valid");
  }
  const id = Number(value);
  if (!Number.isSafeInteger(id) || id < 1) {
    throw new ApiError(422, "ID kategori tidak valid");
  }
  return id;
};

const readCategory = (body: unknown): { name: string; description: string | null } => {
  const data = body as Record<string, unknown> | null;
  const name = typeof data?.name === "string" ? data.name.trim() : "";
  const description =
    data?.description === undefined || data.description === null || data.description === ""
      ? null
      : typeof data.description === "string"
        ? data.description.trim()
        : undefined;

  if (name.length < 2 || name.length > 100) {
    throw new ApiError(422, "Nama kategori harus berisi 2 sampai 100 karakter");
  }
  if (description === undefined || (description !== null && description.length > 2000)) {
    throw new ApiError(422, "Deskripsi kategori tidak valid");
  }
  return { name, description };
};

export const listCategories: RequestHandler = async (_req, res) => {
  const [rows] = await database.query<CategoryRow[]>(
    "SELECT id, name, description, created_at, updated_at FROM categories ORDER BY name",
  );
  res.status(200).json({ success: true, message: "Daftar kategori", data: { categories: rows } });
};

export const getCategory: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const [rows] = await database.execute<CategoryRow[]>(
    "SELECT id, name, description, created_at, updated_at FROM categories WHERE id = ?",
    [id],
  );
  if (!rows[0]) {
    throw new ApiError(404, "Kategori tidak ditemukan");
  }
  res.status(200).json({ success: true, message: "Detail kategori", data: { category: rows[0] } });
};

export const createCategory: RequestHandler = async (req, res) => {
  const category = readCategory(req.body);
  const [result] = await database.execute<ResultSetHeader>(
    "INSERT INTO categories (name, description) VALUES (?, ?)",
    [category.name, category.description],
  );
  res.status(201).json({
    success: true,
    message: "Kategori berhasil dibuat",
    data: { category: { id: result.insertId, ...category } },
  });
};

export const updateCategory: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const category = readCategory(req.body);
  const [result] = await database.execute<ResultSetHeader>(
    "UPDATE categories SET name = ?, description = ? WHERE id = ?",
    [category.name, category.description, id],
  );
  if (result.affectedRows === 0) {
    throw new ApiError(404, "Kategori tidak ditemukan");
  }
  res.status(200).json({
    success: true,
    message: "Kategori berhasil diperbarui",
    data: { category: { id, ...category } },
  });
};

export const deleteCategory: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const [categories] = await database.execute<CategoryRow[]>(
    "SELECT id, name, description, created_at, updated_at FROM categories WHERE id = ?",
    [id],
  );
  if (!categories[0]) {
    throw new ApiError(404, "Kategori tidak ditemukan");
  }
  const [products] = await database.execute<RowDataPacket[]>(
    "SELECT id FROM products WHERE category_id = ? LIMIT 1",
    [id],
  );
  if (products.length > 0) {
    throw new ApiError(409, "Kategori tidak dapat dihapus karena masih digunakan produk");
  }
  await database.execute("DELETE FROM categories WHERE id = ?", [id]);
  res.status(200).json({ success: true, message: "Kategori berhasil dihapus", data: null });
};