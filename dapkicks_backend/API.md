# DAPKICKS REST API

Base URL: `http://localhost:3000`

Successful responses use `{ "success": true, "message": "...", "data": ... }`.
Errors use `{ "success": false, "message": "..." }`. Protected endpoints require
`Authorization: Bearer <token>`. Registering always creates a `customer`; create
administrative accounts through the interactive seed command.

Example login response:

```json
{
  "success": true,
  "message": "Login berhasil",
  "data": {
    "user": { "id": 7, "name": "Daffa", "email": "daffa@example.com", "role": "customer" },
    "token": "<JWT>"
  }
}
```

Example validation error:

```json
{ "success": false, "message": "Harga harus lebih dari 0 dan maksimal 99.999.999,99" }
```

## Run locally

From `dapkicks_backend`:

```powershell
npm run db:install
npm run seed:user -- admin
npm run seed:user -- customer
npm run dev
```

The seed command prompts for name, email, and a masked password. It never uses a
default password and does not change an existing account. Copy `.env.example` to
`.env` and configure the local MySQL connection, a JWT secret of at least 32
bytes, and Cloudinary credentials before using image upload. Set `DB_SSL_CA` to
the trusted CA certificate when the database requires TLS. Create the database
named by `DB_NAME` before running `npm run db:install`.

## Deploy to Vercel

When importing this repository into Vercel, set the project **Root Directory**
to `dapkicks_backend`. Vercel serves the Express application exported by
`src/app.ts`; `src/start.ts` is only the local server launcher.

Add the variables from `.env.example` in the Vercel project's Environment
Variables settings (for each environment you deploy to). Do not upload `.env`.
Use a MySQL host reachable from Vercel; `localhost` refers to the Vercel
runtime, not your computer. Set `DB_NAME` to the existing database name on your
provider. For Aiven, download the service CA certificate and set its PEM contents
as `DB_SSL_CA`; TLS certificate verification remains enabled. Use a `JWT_SECRET`
of at least 32 bytes. Cloudinary variables are needed for product image uploads.

After deployment, verify `GET /health` and an API endpoint such as
`GET /api/products`. The health route checks the API process only; database
availability is exercised by database-backed endpoints.

## Authentication

| Method | Path | Access |
| --- | --- | --- |
| POST | `/api/auth/register` | Public |
| POST | `/api/auth/login` | Public |
| GET | `/api/auth/me` | Authenticated |

Register and login request:

```json
{ "name": "Daffa", "email": "daffa@example.com", "password": "a-strong-password" }
```

Login omits `name`. Both return `data.user` (id, name, email, role) and
`data.token`. Password hashes are never returned. Logout is performed by the
client discarding its token.

## Categories

| Method | Path | Access |
| --- | --- | --- |
| GET | `/api/categories` | Public |
| GET | `/api/categories/:id` | Public |
| POST | `/api/categories` | Admin |
| PUT | `/api/categories/:id` | Admin |
| DELETE | `/api/categories/:id` | Admin |

Create/update body:

```json
{ "name": "Running", "description": "Running shoes" }
```

Deleting a category referenced by a product returns `409 Conflict`.

## Products

| Method | Path | Access |
| --- | --- | --- |
| GET | `/api/products` | Public |
| GET | `/api/products/:id` | Public |
| POST | `/api/products` | Admin |
| PUT | `/api/products/:id` | Admin |
| DELETE | `/api/products/:id` | Admin |

List filters: `q`, `category_id`, `page` (default 1), and `limit` (default 20,
maximum 100). Responses include `data.products` and pagination metadata.

Create/update fields: `category_id`, `name`, `description`, `price`, and
`stock`. Send JSON if no image is changed, or `multipart/form-data` with those
fields and an optional `image` file (JPEG, PNG, or WebP; maximum 5 MB).
`remove_image=true` on update removes the existing image. Images are stored in
Cloudinary; API responses expose `image_url`, not the Cloudinary public ID.

A product referenced by order history cannot be deleted (`409 Conflict`).

## Orders

| Method | Path | Access |
| --- | --- | --- |
| POST | `/api/orders` | Customer |
| GET | `/api/orders` | Admin: all; customer: own |
| GET | `/api/orders/:id` | Admin or owning customer |
| PATCH | `/api/orders/:id/status` | Admin |

Checkout body:

```json
{ "items": [{ "product_id": 12, "quantity": 2 }] }
```

The API reads current prices and stock from MySQL; client-supplied prices are
ignored. Checkout is atomic and stores a price snapshot per order item.

Example checkout response:

```json
{
  "success": true,
  "message": "Pesanan berhasil dibuat dan menunggu konfirmasi admin",
  "data": {
    "order": {
      "id": 19,
      "user_id": 7,
      "total_price": "250000.00",
      "status": "pending",
      "items": [{ "product_id": 12, "product_name": "Runner", "quantity": 2, "price": "125000.00" }]
    }
  }
}
```

Admin status update:

```json
{ "status": "processing" }
```

Allowed transitions: `pending -> processing|cancelled`,
`processing -> shipped|cancelled`, and `shipped -> completed`. Cancellation
restores stock within the same transaction and cannot be repeated.

## Health and error codes

`GET /` and `GET /health` confirm that the API process is responding; the
backend does not serve the frontend application. Database connectivity is
verified by database-backed endpoints. Common error codes are `400`
(malformed request), `401` (missing/invalid token), `403` (role denied), `404`
(not found), `409` (duplicate, stock conflict, or invalid transition), `413`
(oversized image), and `422` (validation).
