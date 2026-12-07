import assert from "node:assert/strict";
import { once } from "node:events";
import { randomUUID } from "node:crypto";
import type { AddressInfo } from "node:net";
import type { Server } from "node:http";
import { after, before, test } from "node:test";
import bcrypt from "bcryptjs";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import app from "../app";
import database from "../config/database";
import { productImageStorage, type ProductImageStorage } from "../config/cloudinary";

interface ApiEnvelope {
  success: boolean;
  message: string;
  data: unknown;
}

interface ApiResult {
  status: number;
  body: ApiEnvelope;
}

const record = (value: unknown): Record<string, unknown> => {
  assert.equal(typeof value, "object");
  assert.notEqual(value, null);
  return value as Record<string, unknown>;
};

const stringField = (value: unknown, key: string): string => {
  const field = record(value)[key];
  if (typeof field !== "string") {
    throw new TypeError(`Expected ${key} to be a string`);
  }
  return field;
};

const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const fixtureTag = randomUUID().replace(/-/g, "");
const customerPassword = `Customer!${fixtureTag}Test`;
const adminPassword = `Admin!${fixtureTag}Test`;
const customerEmail = `dap-test-${fixtureTag}@example.test`;
const secondCustomerEmail = `dap-test-other-${fixtureTag}@example.test`;
const adminEmail = `dap-test-admin-${fixtureTag}@example.test`;
const shortPasswordEmail = `dap-test-short-${fixtureTag}@example.test`;
const trackedOrderIds: number[] = [];
const trackedProductIds: number[] = [];
const trackedCategoryIds: number[] = [];
const originalStorage: ProductImageStorage = {
  upload: productImageStorage.upload,
  delete: productImageStorage.delete,
};
let server: Server | undefined;
let baseUrl = "";

const api = async (
  path: string,
  options: { method?: string; body?: unknown; token?: string } = {},
): Promise<ApiResult> => {
  const headers: Record<string, string> = { connection: "close" };
  if (options.token) headers.authorization = `Bearer ${options.token}`;
  if (options.body !== undefined) headers["content-type"] = "application/json";
  const response = await fetch(`${baseUrl}${path}`, {
    method: options.method ?? "GET",
    headers,
    body: options.body === undefined ? undefined : JSON.stringify(options.body),
  });
  return { status: response.status, body: await response.json() as ApiEnvelope };
};

const uploadApi = async (path: string, form: FormData, token: string): Promise<ApiResult> => {
  const response = await fetch(`${baseUrl}${path}`, {
    method: "POST",
    headers: { authorization: `Bearer ${token}`, connection: "close" },
    body: form,
  });
  return { status: response.status, body: await response.json() as ApiEnvelope };
};

const productForm = (categoryId: number, name: string, image: Blob): FormData => {
  const form = new FormData();
  form.set("category_id", String(categoryId));
  form.set("name", name);
  form.set("description", "Testing image upload");
  form.set("price", "120000.00");
  form.set("stock", "3");
  form.set("image", image, "shoe.png");
  return form;
};

before(async () => {
  const connection = await database.getConnection();
  connection.release();
  server = app.listen(0, "127.0.0.1");
  await once(server, "listening");
  const address = server.address() as AddressInfo;
  baseUrl = `http://127.0.0.1:${address.port}`;
});

after(async () => {
  try {
    if (trackedOrderIds.length) {
      const placeholders = trackedOrderIds.map(() => "?").join(", ");
      await database.execute(`DELETE FROM order_items WHERE order_id IN (${placeholders})`, trackedOrderIds);
      await database.execute(`DELETE FROM orders WHERE id IN (${placeholders})`, trackedOrderIds);
    }
    if (trackedProductIds.length) {
      const placeholders = trackedProductIds.map(() => "?").join(", ");
      await database.execute(`DELETE FROM products WHERE id IN (${placeholders})`, trackedProductIds);
    }
    if (trackedCategoryIds.length) {
      const placeholders = trackedCategoryIds.map(() => "?").join(", ");
      await database.execute(`DELETE FROM categories WHERE id IN (${placeholders})`, trackedCategoryIds);
    }
    await database.execute(
      "DELETE FROM users WHERE email IN (?, ?, ?, ?)",
      [customerEmail, secondCustomerEmail, adminEmail, shortPasswordEmail],
    );
  } finally {
    productImageStorage.upload = originalStorage.upload;
    productImageStorage.delete = originalStorage.delete;
    if (server) {
      server.close();
      await once(server, "close");
    }
    await database.end();
  }
});

test("authentication, authorization, catalog, image upload, checkout, and order transitions", async () => {
  const rootResponse = await api("/");
  assert.equal(rootResponse.status, 200);
  assert.equal(rootResponse.body.success, true);

  const registerResponse = await api("/api/auth/register", {
    method: "POST",
    body: { name: "Test Customer", email: customerEmail, password: customerPassword, role: "admin" },
  });
  assert.equal(registerResponse.status, 201);
  const customer = record(record(registerResponse.body.data).user);
  assert.equal(customer.role, "customer");
  assert.equal("password" in customer, false);
  const customerToken = stringField(registerResponse.body.data, "token");

  assert.equal((await api("/api/auth/register", {
    method: "POST",
    body: { name: "Duplicate", email: customerEmail, password: customerPassword },
  })).status, 409);
  assert.equal((await api("/api/auth/login", {
    method: "POST",
    body: { email: customerEmail, password: "wrong" },
  })).status, 401);
  assert.equal((await api("/api/auth/register", {
    method: "POST",
    body: { name: "Short Password", email: shortPasswordEmail, password: "short" },
  })).status, 422);
  assert.equal((await api("/api/auth/me")).status, 401);
  assert.equal((await api("/api/auth/me", { token: "invalid.token.value" })).status, 401);
  assert.equal((await api("/api/auth/me", { token: customerToken })).status, 200);

  const secondRegister = await api("/api/auth/register", {
    method: "POST",
    body: { name: "Other Customer", email: secondCustomerEmail, password: customerPassword },
  });
  assert.equal(secondRegister.status, 201);
  const secondCustomerToken = stringField(secondRegister.body.data, "token");
  assert.equal((await api("/api/categories", {
    method: "POST",
    token: customerToken,
    body: { name: "Customer Forbidden" },
  })).status, 403);

  const adminHash = await bcrypt.hash(adminPassword, 12);
  const [adminInsert] = await database.execute<ResultSetHeader>(
    "INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, 'admin')",
    ["Test Admin", adminEmail, adminHash],
  );
  const adminId = adminInsert.insertId;
  assert.ok(adminId > 0);
  const adminLogin = await api("/api/auth/login", {
    method: "POST",
    body: { email: adminEmail, password: adminPassword },
  });
  assert.equal(adminLogin.status, 200);
  const adminToken = stringField(adminLogin.body.data, "token");

  const categoryResponse = await api("/api/categories", {
    method: "POST",
    token: adminToken,
    body: { name: `Category ${fixtureTag}`, description: "Integration test category" },
  });
  assert.equal(categoryResponse.status, 201);
  const categoryId = Number(record(record(categoryResponse.body.data).category).id);
  trackedCategoryIds.push(categoryId);
  assert.equal((await api(`/api/categories/${categoryId}`)).status, 200);
  assert.equal((await api(`/api/categories/${categoryId}`, {
    method: "PUT",
    token: adminToken,
    body: { name: `Updated ${fixtureTag}`, description: "Updated" },
  })).status, 200);
  assert.equal((await api("/api/categories", {
    method: "POST",
    token: adminToken,
    body: { name: "x" },
  })).status, 422);

  const productResponse = await api("/api/products", {
    method: "POST",
    token: adminToken,
    body: {
      category_id: categoryId,
      name: `Test Shoe ${fixtureTag}`,
      description: "Integration test product",
      price: "125000.00",
      stock: 5,
    },
  });
  assert.equal(productResponse.status, 201);
  const productId = Number(record(record(productResponse.body.data).product).id);
  trackedProductIds.push(productId);
  assert.equal((await api("/api/products", {
    method: "POST",
    token: adminToken,
    body: { category_id: categoryId, name: "Invalid Price", price: -1, stock: 2 },
  })).status, 422);
  assert.equal((await api(`/api/products?q=${encodeURIComponent(fixtureTag)}&category_id=${categoryId}`)).status, 200);
  assert.equal((await api(`/api/products/${productId}`)).status, 200);
  assert.equal((await api("/api/products", {
    method: "POST",
    token: customerToken,
    body: { category_id: categoryId, name: "Forbidden", price: 100, stock: 1 },
  })).status, 403);

  const uploadedIds: string[] = [];
  const deletedIds: string[] = [];
  let uploadNumber = 0;
  productImageStorage.upload = async (buffer) => {
    assert.ok(buffer.length >= 8);
    uploadNumber += 1;
    const publicId = `test/${fixtureTag}/${uploadNumber}`;
    uploadedIds.push(publicId);
    return { url: `https://images.example.test/${uploadNumber}.png`, publicId };
  };
  productImageStorage.delete = async (publicId) => {
    deletedIds.push(publicId);
  };

  const badMime = new FormData();
  badMime.set("image", new Blob(["not an image"], { type: "application/pdf" }), "bad.pdf");
  assert.equal((await uploadApi("/api/products", badMime, adminToken)).status, 422);

  const badSignature = productForm(categoryId, `Bad image ${fixtureTag}`, new Blob(["not png"], { type: "image/png" }));
  assert.equal((await uploadApi("/api/products", badSignature, adminToken)).status, 422);

  const oversized = productForm(
    categoryId,
    `Oversized ${fixtureTag}`,
    new Blob([new Uint8Array(5 * 1024 * 1024 + 1)], { type: "image/png" }),
  );
  assert.equal((await uploadApi("/api/products", oversized, adminToken)).status, 413);

  const imageProductResponse = await uploadApi(
    "/api/products",
    productForm(categoryId, `Image Shoe ${fixtureTag}`, new Blob([png], { type: "image/png" })),
    adminToken,
  );
  assert.equal(imageProductResponse.status, 201);
  const imageProductId = Number(record(record(imageProductResponse.body.data).product).id);
  trackedProductIds.push(imageProductId);
  assert.equal(record(record(imageProductResponse.body.data).product).image_url, `https://images.example.test/1.png`);

  const updateForm = productForm(categoryId, `Updated Image Shoe ${fixtureTag}`, new Blob([png], { type: "image/png" }));
  const updateImageResponse = await apiFormPut(`/api/products/${imageProductId}`, updateForm, adminToken);
  assert.equal(updateImageResponse.status, 200);
  assert.deepEqual(deletedIds, [uploadedIds[0]]);
  assert.equal((await api(`/api/products/${imageProductId}`, { method: "DELETE", token: adminToken })).status, 200);
  assert.deepEqual(deletedIds, uploadedIds);

  const lowStockResponse = await api("/api/products", {
    method: "POST",
    token: adminToken,
    body: {
      category_id: categoryId,
      name: `Low Stock ${fixtureTag}`,
      price: "100.00",
      stock: 1,
    },
  });
  assert.equal(lowStockResponse.status, 201);
  const lowStockId = Number(record(record(lowStockResponse.body.data).product).id);
  trackedProductIds.push(lowStockId);

  const insufficient = await api("/api/orders", {
    method: "POST",
    token: customerToken,
    body: {
      items: [{ product_id: productId, quantity: 1 }, { product_id: lowStockId, quantity: 2 }],
    },
  });
  assert.equal(insufficient.status, 409);
  const [unchangedRows] = await database.execute<RowDataPacket[]>(
    "SELECT id, stock FROM products WHERE id IN (?, ?) ORDER BY id",
    [productId, lowStockId],
  );
  assert.deepEqual(unchangedRows.map((row) => Number(row.stock)), [5, 1]);

  let missingProductId = 2147000000;
  const [missingRows] = await database.execute<RowDataPacket[]>(
    "SELECT id FROM products WHERE id = ?",
    [missingProductId],
  );
  if (missingRows.length) missingProductId -= 1;
  assert.equal((await api("/api/orders", {
    method: "POST",
    token: customerToken,
    body: { items: [{ product_id: missingProductId, quantity: 1 }] },
  })).status, 404);

  const orderResponse = await api("/api/orders", {
    method: "POST",
    token: customerToken,
    body: { items: [{ product_id: productId, quantity: 2, price: 0.01 }] },
  });
  assert.equal(orderResponse.status, 201);
  const order = record(record(orderResponse.body.data).order);
  const orderId = Number(order.id);
  trackedOrderIds.push(orderId);
  assert.equal(order.total_price, "250000.00");
  const [snapshotRows] = await database.execute<RowDataPacket[]>(
    "SELECT price, quantity FROM order_items WHERE order_id = ?",
    [orderId],
  );
  assert.equal(snapshotRows[0].price, "125000.00");
  assert.equal(Number(snapshotRows[0].quantity), 2);

  assert.equal((await api(`/api/orders/${orderId}`, { token: secondCustomerToken })).status, 404);
  const secondCustomerOrders = await api("/api/orders", { token: secondCustomerToken });
  const secondOrders = record(secondCustomerOrders.body.data).orders as unknown[];
  assert.equal(secondOrders.length, 0);
  const ownerOrders = await api("/api/orders?page=1&limit=1", { token: customerToken });
  assert.equal(record(ownerOrders.body.data).pagination && record(record(ownerOrders.body.data).pagination).total, 1);
  const adminOrders = await api("/api/orders", { token: adminToken });
  assert.ok((record(adminOrders.body.data).orders as unknown[]).some((entry) => Number(record(entry).id) === orderId));
  assert.equal((await api(`/api/orders/${orderId}/status`, {
    method: "PATCH",
    token: customerToken,
    body: { status: "cancelled" },
  })).status, 403);
  assert.equal((await api(`/api/orders/${orderId}`, { token: adminToken })).status, 200);
  assert.equal((await api(`/api/orders/${orderId}/status`, {
    method: "PATCH",
    token: adminToken,
    body: { status: "processing" },
  })).status, 200);
  assert.equal((await api(`/api/orders/${orderId}/status`, {
    method: "PATCH",
    token: adminToken,
    body: { status: "cancelled" },
  })).status, 200);
  assert.equal((await api(`/api/orders/${orderId}/status`, {
    method: "PATCH",
    token: adminToken,
    body: { status: "cancelled" },
  })).status, 409);
  const [restoredRows] = await database.execute<RowDataPacket[]>(
    "SELECT stock FROM products WHERE id = ?",
    [productId],
  );
  assert.equal(Number(restoredRows[0].stock), 5);
  const shippedOrderResponse = await api("/api/orders", {
    method: "POST",
    token: customerToken,
    body: { items: [{ product_id: productId, quantity: 1 }] },
  });
  assert.equal(shippedOrderResponse.status, 201);
  const shippedOrderId = Number(record(record(shippedOrderResponse.body.data).order).id);
  trackedOrderIds.push(shippedOrderId);
  assert.equal((await api(`/api/orders/${shippedOrderId}/status`, {
    method: "PATCH",
    token: adminToken,
    body: { status: "invalid" },
  })).status, 422);
  for (const status of ["processing", "shipped", "completed"]) {
    assert.equal((await api(`/api/orders/${shippedOrderId}/status`, {
      method: "PATCH",
      token: adminToken,
      body: { status },
    })).status, 200);
  }
  assert.equal((await api(`/api/orders/${shippedOrderId}/status`, {
    method: "PATCH",
    token: adminToken,
    body: { status: "cancelled" },
  })).status, 409);
  assert.equal((await api(`/api/products/${productId}`, { method: "DELETE", token: adminToken })).status, 409);
  assert.equal((await api(`/api/categories/${categoryId}`, { method: "DELETE", token: adminToken })).status, 409);

  const extraCategory = await api("/api/categories", {
    method: "POST",
    token: adminToken,
    body: { name: `Unused ${fixtureTag}` },
  });
  assert.equal(extraCategory.status, 201);
  const extraCategoryId = Number(record(record(extraCategory.body.data).category).id);
  trackedCategoryIds.push(extraCategoryId);
  assert.equal((await api(`/api/categories/${extraCategoryId}`, { method: "DELETE", token: adminToken })).status, 200);
  trackedCategoryIds.pop();
});

const apiFormPut = async (path: string, form: FormData, token: string): Promise<ApiResult> => {
  const response = await fetch(`${baseUrl}${path}`, {
    method: "PUT",
    headers: { authorization: `Bearer ${token}`, connection: "close" },
    body: form,
  });
  return { status: response.status, body: await response.json() as ApiEnvelope };
};
