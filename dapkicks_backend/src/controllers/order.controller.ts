import type { RequestHandler } from "express";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import database from "../config/database";
import { ApiError } from "../middleware/error.middleware";
import type { UserRole } from "../types/auth";

type OrderStatus = "pending" | "processing" | "shipped" | "completed" | "cancelled";
const statuses = new Set<OrderStatus>(["pending", "processing", "shipped", "completed", "cancelled"]);

interface ProductForOrder extends RowDataPacket {
  id: number;
  name: string;
  price: string;
  stock: number;
}

interface OrderRow extends RowDataPacket {
  id: number;
  user_id: number;
  customer_name?: string;
  total_price: string;
  status: OrderStatus;
  created_at: Date;
  updated_at: Date;
  product_id?: number | null;
  product_name?: string | null;
  image_url?: string | null;
  quantity?: number | null;
  price?: string | null;
}

const parseId = (value: string | string[]): number => {
  if (typeof value !== "string") {
    throw new ApiError(422, "ID pesanan tidak valid");
  }
  const id = Number(value);
  if (!Number.isSafeInteger(id) || id < 1) {
    throw new ApiError(422, "ID pesanan tidak valid");
  }
  return id;
};

const parseItems = (body: unknown): Array<{ productId: number; quantity: number }> => {
  const items = (body as Record<string, unknown> | null)?.items;
  if (!Array.isArray(items) || items.length < 1 || items.length > 50) {
    throw new ApiError(422, "Pesanan harus berisi 1 sampai 50 item");
  }

  const quantities = new Map<number, number>();
  for (const item of items) {
    if (!item || typeof item !== "object") {
      throw new ApiError(422, "Format item pesanan tidak valid");
    }
    const data = item as Record<string, unknown>;
    const productId = data.product_id;
    const quantity = data.quantity;
    if (
      typeof productId !== "number" ||
      !Number.isSafeInteger(productId) ||
      productId < 1 ||
      typeof quantity !== "number" ||
      !Number.isSafeInteger(quantity) ||
      quantity < 1 ||
      quantity > 10000
    ) {
      throw new ApiError(422, "ID produk dan jumlah harus berupa bilangan bulat yang valid");
    }
    const combined = (quantities.get(productId) ?? 0) + quantity;
    if (combined > 10000) {
      throw new ApiError(422, "Jumlah produk tidak boleh melebihi 10.000");
    }
    quantities.set(productId, combined);
  }
  return [...quantities].map(([productId, quantity]) => ({ productId, quantity }));
};

const decimalToCents = (price: string): number => {
  if (!/^\d+(?:\.\d{1,2})?$/.test(price)) {
    throw new ApiError(500, "Harga produk di database tidak valid");
  }
  const [whole, fraction = ""] = price.split(".");
  return Number(whole) * 100 + Number(fraction.padEnd(2, "0"));
};

export const createOrder: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new ApiError(401, "Autentikasi diperlukan");
  }
  const items = parseItems(req.body);
  const ids = items.map((item) => item.productId).sort((a, b) => a - b);
  const connection = await database.getConnection();
  let transactionStarted = false;

  try {
    await connection.beginTransaction();
    transactionStarted = true;
    const placeholders = ids.map(() => "?").join(", ");
    const [products] = await connection.execute<ProductForOrder[]>(
      `SELECT id, name, price, stock FROM products WHERE id IN (${placeholders}) ORDER BY id FOR UPDATE`,
      ids,
    );
    const productById = new Map(products.map((product) => [product.id, product]));

    for (const item of items) {
      const product = productById.get(item.productId);
      if (!product) {
        throw new ApiError(404, `Produk dengan ID ${item.productId} tidak ditemukan`);
      }
      if (product.stock < item.quantity) {
        throw new ApiError(409, `Stok produk "${product.name}" tidak mencukupi`);
      }
    }

    const totalCents = items.reduce((total, item) => {
      const product = productById.get(item.productId)!;
      return total + decimalToCents(product.price) * item.quantity;
    }, 0);
    if (!Number.isSafeInteger(totalCents) || totalCents <= 0 || totalCents > 999999999999) {
      throw new ApiError(422, "Total pesanan tidak valid");
    }
    const totalPrice = `${Math.floor(totalCents / 100)}.${String(totalCents % 100).padStart(2, "0")}`;

    const [orderResult] = await connection.execute<ResultSetHeader>(
      "INSERT INTO orders (user_id, total_price, status) VALUES (?, ?, 'pending')",
      [req.user.id, totalPrice],
    );
    for (const item of items) {
      const product = productById.get(item.productId)!;
      const [itemResult] = await connection.execute<ResultSetHeader>(
        "INSERT INTO order_items (order_id, product_id, quantity, price) VALUES (?, ?, ?, ?)",
        [orderResult.insertId, product.id, item.quantity, product.price],
      );
      if (itemResult.affectedRows !== 1) {
        throw new ApiError(500, "Item pesanan gagal disimpan");
      }

      const [stockResult] = await connection.execute<ResultSetHeader>(
        "UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?",
        [item.quantity, product.id, item.quantity],
      );
      if (stockResult.affectedRows !== 1) {
        throw new ApiError(409, `Stok produk "${product.name}" berubah, silakan coba lagi`);
      }
    }

    await connection.commit();
    transactionStarted = false;
    res.status(201).json({
      success: true,
      message: "Pesanan berhasil dibuat dan menunggu konfirmasi admin",
      data: {
        order: {
          id: orderResult.insertId,
          user_id: req.user.id,
          total_price: totalPrice,
          status: "pending",
          items: items.map((item) => {
            const product = productById.get(item.productId)!;
            return {
              product_id: product.id,
              product_name: product.name,
              quantity: item.quantity,
              price: product.price,
            };
          }),
        },
      },
    });
  } catch (error) {
    if (transactionStarted) {
      await connection.rollback();
    }
    throw error;
  } finally {
    connection.release();
  }
};

const isValidStatus = (value: unknown): value is OrderStatus =>
  typeof value === "string" && statuses.has(value as OrderStatus);

export const listOrders: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new ApiError(401, "Autentikasi diperlukan");
  }
  const page = req.query.page === undefined ? 1 : Number(req.query.page);
  const limit = req.query.limit === undefined ? 20 : Number(req.query.limit);
  if (!Number.isSafeInteger(page) || page < 1 || !Number.isSafeInteger(limit) || limit < 1 || limit > 100) {
    throw new ApiError(422, "Pagination tidak valid (page >= 1, limit 1 sampai 100)");
  }

  const conditions: string[] = [];
  const values: Array<number | string> = [];
  if (req.user.role === "customer") {
    conditions.push("o.user_id = ?");
    values.push(req.user.id);
  }
  if (req.query.status !== undefined) {
    if (!isValidStatus(req.query.status)) {
      throw new ApiError(422, "Status pesanan tidak valid");
    }
    conditions.push("o.status = ?");
    values.push(req.query.status);
  }
  const where = conditions.length ? `WHERE ${conditions.join(" AND ")}` : "";
  const [countRows] = await database.execute<RowDataPacket[]>(
    `SELECT COUNT(*) AS total FROM orders o ${where}`,
    values,
  );
  const offset = (page - 1) * limit;
  const [rows] = await database.execute<OrderRow[]>(
    `SELECT o.id, o.user_id, u.name AS customer_name, o.total_price, o.status, o.created_at, o.updated_at,
            oi.product_id, p.name AS product_name, p.image_url, oi.quantity, oi.price
     FROM orders o JOIN users u ON u.id = o.user_id
     LEFT JOIN order_items oi ON oi.order_id = o.id
     LEFT JOIN products p ON p.id = oi.product_id
     ${where} ORDER BY o.created_at DESC, o.id DESC LIMIT ? OFFSET ?`,
    [...values, limit, offset],
  );

  const orders = new Map<number, Record<string, unknown>>();
  for (const row of rows) {
    let order = orders.get(row.id);
    if (!order) {
      order = {
        id: row.id,
        user_id: row.user_id,
        ...(req.user.role === "admin" ? { customer_name: row.customer_name } : {}),
        total_price: row.total_price,
        status: row.status,
        created_at: row.created_at,
        updated_at: row.updated_at,
        items: [],
      };
      orders.set(row.id, order);
    }
    if (row.product_id !== null && row.product_id !== undefined) {
      (order.items as Array<Record<string, unknown>>).push({
        product_id: row.product_id,
        product_name: row.product_name,
        image_url: row.image_url,
        quantity: row.quantity,
        price: row.price,
      });
    }
  }

  res.status(200).json({
    success: true,
    message: "Daftar pesanan",
    data: { orders: [...orders.values()], pagination: { page, limit, total: Number(countRows[0].total) } },
  });
};

export const getOrder: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new ApiError(401, "Autentikasi diperlukan");
  }
  const id = parseId(req.params.id);
  const conditions = req.user.role === "admin" ? "o.id = ?" : "o.id = ? AND o.user_id = ?";
  const values = req.user.role === "admin" ? [id] : [id, req.user.id];
  const [rows] = await database.execute<OrderRow[]>(
    `SELECT o.id, o.user_id, u.name AS customer_name, o.total_price, o.status, o.created_at, o.updated_at,
            oi.product_id, p.name AS product_name, p.image_url, oi.quantity, oi.price
     FROM orders o JOIN users u ON u.id = o.user_id
     LEFT JOIN order_items oi ON oi.order_id = o.id
     LEFT JOIN products p ON p.id = oi.product_id
     WHERE ${conditions}`,
    values,
  );
  if (!rows.length) {
    throw new ApiError(404, "Pesanan tidak ditemukan");
  }
  const first = rows[0];
  res.status(200).json({
    success: true,
    message: "Detail pesanan",
    data: {
      order: {
        id: first.id,
        user_id: first.user_id,
        ...(req.user.role === "admin" ? { customer_name: first.customer_name } : {}),
        total_price: first.total_price,
        status: first.status,
        created_at: first.created_at,
        updated_at: first.updated_at,
        items: rows
          .filter((row) => row.product_id !== null && row.product_id !== undefined)
          .map((row) => ({
            product_id: row.product_id,
            product_name: row.product_name,
            image_url: row.image_url,
            quantity: row.quantity,
            price: row.price,
          })),
      },
    },
  });
};

const allowedTransitions: Record<OrderStatus, OrderStatus[]> = {
  pending: ["processing", "cancelled"],
  processing: ["shipped", "cancelled"],
  shipped: ["completed"],
  completed: [],
  cancelled: [],
};

export const updateOrderStatus: RequestHandler = async (req, res) => {
  const id = parseId(req.params.id);
  const nextStatus: unknown = (req.body as Record<string, unknown> | null)?.status;
  if (!isValidStatus(nextStatus)) {
    throw new ApiError(422, "Status pesanan tidak valid");
  }

  const connection = await database.getConnection();
  let transactionStarted = false;
  try {
    await connection.beginTransaction();
    transactionStarted = true;
    const [orders] = await connection.execute<OrderRow[]>(
      "SELECT id, user_id, total_price, status FROM orders WHERE id = ? FOR UPDATE",
      [id],
    );
    const order = orders[0];
    if (!order) {
      throw new ApiError(404, "Pesanan tidak ditemukan");
    }
    if (!allowedTransitions[order.status].includes(nextStatus)) {
      throw new ApiError(409, `Transisi status ${order.status} ke ${nextStatus} tidak diizinkan`);
    }

    if (nextStatus === "cancelled") {
      const [items] = await connection.execute<RowDataPacket[]>(
        "SELECT product_id, quantity FROM order_items WHERE order_id = ? ORDER BY product_id FOR UPDATE",
        [id],
      );
      for (const item of items) {
        await connection.execute(
          "UPDATE products SET stock = stock + ? WHERE id = ?",
          [item.quantity, item.product_id],
        );
      }
    }

    await connection.execute("UPDATE orders SET status = ? WHERE id = ?", [nextStatus, id]);
    await connection.commit();
    transactionStarted = false;
    res.status(200).json({
      success: true,
      message: `Status pesanan berhasil diubah menjadi ${nextStatus}`,
      data: { order: { id, status: nextStatus } },
    });
  } catch (error) {
    if (transactionStarted) {
      await connection.rollback();
    }
    throw error;
  } finally {
    connection.release();
  }
};