import type { RequestHandler } from "express";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import database from "../config/database";
import { productImageStorage, type UploadedImage } from "../config/cloudinary";
import { ApiError } from "../middleware/error.middleware";
import { validateImageSignature } from "../middleware/upload.middleware";

interface ProductRow extends RowDataPacket {
  id: number;
  category_id: number;
  category_name?: string;
  name: string;
  description: string | null;
  price: string;
  stock: number;
  image_url: string | null;
  image_public_id: string | null;
  created_at: Date;
  updated_at: Date;
}

const productColumns =
  "p.id, p.category_id, c.name AS category_name, p.name, p.description, p.price, p.stock, p.image_url, p.created_at, p.updated_at";

const parseId = (value: string | string[], label = "ID produk"): number => {
  if (typeof value !== "string") {
    throw new ApiError(422, `${label} tidak valid`);
  }
  const id = Number(value);
  if (!Number.isSafeInteger(id) || id < 1) {
    throw new ApiError(422, `${label} tidak valid`);
  }
  return id;
};

const parseProductInput = (body: unknown) => {
  const data = body as Record<string, unknown> | null;
  const name = typeof data?.name === "string" ? data.name.trim() : "";
  const description =
    data?.description === undefined || data.description === null || data.description === ""
      ? null
      : typeof data.description === "string"
        ? data.description.trim()
        : undefined;
  const categoryId = Number(data?.category_id);
  const priceValue = data?.price;
  const priceString = typeof priceValue === "number" ? String(priceValue) : priceValue;
  const stockValue = data?.stock;
  const stockString = typeof stockValue === "number" ? String(stockValue) : stockValue;
  const removeImage = data?.remove_image === true || data?.remove_image === "true";

  if (name.length < 2 || name.length > 150) {
    throw new ApiError(422, "Nama produk harus berisi 2 sampai 150 karakter");
  }
  if (description === undefined || (description !== null && description.length > 5000)) {
    throw new ApiError(422, "Deskripsi produk tidak valid");
  }
  if (!Number.isSafeInteger(categoryId) || categoryId < 1) {
    throw new ApiError(422, "Kategori produk tidak valid");
  }
  if (
    typeof priceString !== "string" ||
    !/^(?:0|[1-9]\d*)(?:\.\d{1,2})?$/.test(priceString) ||
    Number(priceString) <= 0 ||
    Number(priceString) > 99999999.99
  ) {
    throw new ApiError(422, "Harga harus lebih dari 0 dan maksimal 99.999.999,99");
  }
  if (
    typeof stockString !== "string" ||
    !/^(?:0|[1-9]\d*)$/.test(stockString) ||
    !Number.isSafeInteger(Number(stockString)) ||
    Number(stockString) > 2147483647
  ) {
    throw new ApiError(422, "Stok harus berupa bilangan bulat non-negatif");
  }

  return {
    name,
    description,
    categoryId,
    price: Number(priceString).toFixed(2),
    stock: Number(stockString),
    removeImage,
  };
};

const ensureCategory = async (categoryId: number): Promise<void> => {
  const [rows] = await database.execute<RowDataPacket[]>("SELECT id FROM categories WHERE id = ?", [categoryId]);
  if (!rows[0]) {
    throw new ApiError(422, "Kategori produk tidak ditemukan");
  }
};

const uploadIfProvided = async (req: Parameters<RequestHandler>[0]): Promise<UploadedImage | null> => {
  if (!req.file) {
    return null;
  }
  validateImageSignature(req.file.buffer, req.file.mimetype);
  return productImageStorage.upload(req.file.buffer);
};

const cleanupUploadedImage = async (image: UploadedImage | null): Promise<void> => {
  if (!image) return;
  try {
    await productImageStorage.delete(image.publicId);
  } catch (error) {
    console.error("New Cloudinary image cleanup failed:", error);
  }
};

const cleanupOldImage = async (publicId: string | null): Promise<boolean> => {
  if (!publicId) return true;
  try {
    await productImageStorage.delete(publicId);
    return true;
  } catch (error) {
    console.error("Old Cloudinary image cleanup failed:", error);
    return false;
  }
};

export const listProducts: RequestHandler = async (req, res) => {
  const page = req.query.page === undefined ? 1 : Number(req.query.page);
  const limit = req.query.limit === undefined ? 20 : Number(req.query.limit);
  if (!Number.isSafeInteger(page) || page < 1 || !Number.isSafeInteger(limit) || limit < 1 || limit > 100) {
    throw new ApiError(422, "Pagination tidak valid (page >= 1, limit 1 sampai 100)");
  }

  const conditions: string[] = [];
  const values: Array<string | number> = [];
  const search = typeof req.query.q === "string" ? req.query.q.trim() : "";
  if (search.length > 100) {
    throw new ApiError(422, "Pencarian maksimal 100 karakter");
  }
  if (search) {
    conditions.push("(p.name LIKE ? OR p.description LIKE ?)");
    const term = `%${search.replace(/[\\%_]/g, "\\$&")}%`;
    values.push(term, term);
  }
  if (req.query.category_id !== undefined) {
    const categoryId = Number(req.query.category_id);
    if (!Number.isSafeInteger(categoryId) || categoryId < 1) {
      throw new ApiError(422, "Filter kategori tidak valid");
    }
    conditions.push("p.category_id = ?");
    values.push(categoryId);
  }

  const where = conditions.length ? `WHERE ${conditions.join(" AND ")}` : "";
  const offset = (page - 1) * limit;
  const [countRows] = await database.execute<RowDataPacket[]>(
    `SELECT COUNT(*) AS total FROM products p ${where}`,
    values,
  );
  const [rows] = await database.execute<ProductRow[]>(
    `SELECT ${productColumns} FROM products p JOIN categories c ON c.id = p.category_id ${where}
     ORDER BY p.created_at DESC, p.id DESC LIMIT ? OFFSET ?`,
    [...values, limit, offset],
  );
  res.status(200).json({
    success: true,
    message: "Daftar produk",
    data: { products: rows, pagination: { page, limit, total: Number(countRows[0].total) } },
  });
};

export const getProduct: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const [rows] = await database.execute<ProductRow[]>(
    `SELECT ${productColumns} FROM products p JOIN categories c ON c.id = p.category_id WHERE p.id = ?`,
    [id],
  );
  if (!rows[0]) {
    throw new ApiError(404, "Produk tidak ditemukan");
  }
  res.status(200).json({ success: true, message: "Detail produk", data: { product: rows[0] } });
};

export const createProduct: RequestHandler = async (req, res) => {
  const product = parseProductInput(req.body);
  await ensureCategory(product.categoryId);
  const uploaded = await uploadIfProvided(req);

  try {
    const [result] = await database.execute<ResultSetHeader>(
      `INSERT INTO products (category_id, name, description, price, stock, image_url, image_public_id)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [product.categoryId, product.name, product.description, product.price, product.stock, uploaded?.url ?? null, uploaded?.publicId ?? null],
    );
    res.status(201).json({
      success: true,
      message: "Produk berhasil dibuat",
      data: { product: { id: result.insertId, ...product, image_url: uploaded?.url ?? null } },
    });
  } catch (error) {
    await cleanupUploadedImage(uploaded);
    throw error;
  }
};

export const updateProduct: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const product = parseProductInput(req.body);
  if (product.removeImage && req.file) {
    throw new ApiError(422, "Pilih antara mengunggah atau menghapus gambar");
  }
  await ensureCategory(product.categoryId);
  const connection = await database.getConnection();
  let transactionStarted = false;
  let uploaded: UploadedImage | null = null;
  let oldImagePublicId: string | null = null;
  let imageUrl: string | null = null;
  try {
    await connection.beginTransaction();
    transactionStarted = true;
    const [existingRows] = await connection.execute<ProductRow[]>(
      "SELECT id, image_url, image_public_id FROM products WHERE id = ? FOR UPDATE",
      [id],
    );
    const existing = existingRows[0];
    if (!existing) {
      throw new ApiError(404, "Produk tidak ditemukan");
    }

    oldImagePublicId = existing.image_public_id;
    uploaded = await uploadIfProvided(req);
    imageUrl = uploaded?.url ?? (product.removeImage ? null : existing.image_url);
    const imagePublicId = uploaded?.publicId ?? (product.removeImage ? null : existing.image_public_id);
    await connection.execute(
      `UPDATE products SET category_id = ?, name = ?, description = ?, price = ?, stock = ?,
       image_url = ?, image_public_id = ? WHERE id = ?`,
      [product.categoryId, product.name, product.description, product.price, product.stock, imageUrl, imagePublicId, id],
    );
    await connection.commit();
    transactionStarted = false;
  } catch (error) {
    if (transactionStarted) {
      try {
        await connection.rollback();
      } catch (rollbackError) {
        console.error("Product update rollback failed:", rollbackError);
      }
    }
    await cleanupUploadedImage(uploaded);
    throw error;
  } finally {
    connection.release();
  }

  const shouldRemoveOld = Boolean(oldImagePublicId && (uploaded || product.removeImage));
  const oldImageRemoved = shouldRemoveOld ? await cleanupOldImage(oldImagePublicId) : true;
  res.status(200).json({
    success: true,
    message: oldImageRemoved ? "Produk berhasil diperbarui" : "Produk diperbarui, tetapi gambar lama gagal dihapus",
    data: { product: { id, ...product, image_url: imageUrl }, ...(oldImageRemoved ? {} : { warning: "old_image_cleanup_failed" }) },
  });
};

export const deleteProduct: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const connection = await database.getConnection();
  let publicId: string | null = null;
  try {
    await connection.beginTransaction();
    const [rows] = await connection.execute<ProductRow[]>(
      "SELECT id, image_public_id FROM products WHERE id = ? FOR UPDATE",
      [id],
    );
    if (!rows[0]) {
      throw new ApiError(404, "Produk tidak ditemukan");
    }
    const [items] = await connection.execute<RowDataPacket[]>(
      "SELECT id FROM order_items WHERE product_id = ? LIMIT 1",
      [id],
    );
    if (items.length) {
      throw new ApiError(409, "Produk tidak dapat dihapus karena tercatat pada riwayat pesanan");
    }
    publicId = rows[0].image_public_id;
    await connection.execute("DELETE FROM products WHERE id = ?", [id]);
    await connection.commit();
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }

  const imageRemoved = await cleanupOldImage(publicId);
  res.status(200).json({
    success: true,
    message: imageRemoved ? "Produk berhasil dihapus" : "Produk dihapus, tetapi gambar gagal dihapus dari penyimpanan",
    data: { ...(imageRemoved ? {} : { warning: "image_cleanup_failed" }) },
  });
};