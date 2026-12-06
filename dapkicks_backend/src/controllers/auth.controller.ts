import type { RequestHandler } from "express";
import bcrypt from "bcryptjs";
import type { ResultSetHeader, RowDataPacket } from "mysql2";
import database from "../config/database";
import { createAccessToken } from "../middleware/auth.middleware";
import { ApiError } from "../middleware/error.middleware";
import type { AuthenticatedUser, UserRole } from "../types/auth";

interface UserRow extends RowDataPacket, AuthenticatedUser {
  password: string;
}

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const publicUser = (user: AuthenticatedUser): AuthenticatedUser => ({
  id: user.id,
  name: user.name,
  email: user.email,
  role: user.role,
});

export const register: RequestHandler = async (req, res) => {
  const name = typeof req.body?.name === "string" ? req.body.name.trim() : "";
  const email = typeof req.body?.email === "string" ? req.body.email.trim().toLowerCase() : "";
  const password = typeof req.body?.password === "string" ? req.body.password : "";

  if (name.length < 2 || name.length > 100) {
    throw new ApiError(422, "Nama harus berisi 2 sampai 100 karakter");
  }
  if (!emailPattern.test(email) || email.length > 254) {
    throw new ApiError(422, "Format email tidak valid");
  }
  if (password.length < 8 || Buffer.byteLength(password, "utf8") > 72) {
    throw new ApiError(422, "Password harus berisi 8 sampai 72 byte");
  }

  const passwordHash = await bcrypt.hash(password, 12);
  const [result] = await database.execute<ResultSetHeader>(
    "INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, 'customer')",
    [name, email, passwordHash],
  );
  const user: AuthenticatedUser = { id: result.insertId, name, email, role: "customer" };
  res.status(201).json({
    success: true,
    message: "Registrasi berhasil",
    data: { user: publicUser(user), token: createAccessToken(user) },
  });
};

export const login: RequestHandler = async (req, res) => {
  const email = typeof req.body?.email === "string" ? req.body.email.trim().toLowerCase() : "";
  const password = typeof req.body?.password === "string" ? req.body.password : "";
  if (!emailPattern.test(email) || !password) {
    throw new ApiError(422, "Email dan password wajib diisi dengan format yang valid");
  }

  const [rows] = await database.execute<UserRow[]>(
    "SELECT id, name, email, password, role FROM users WHERE email = ? LIMIT 1",
    [email],
  );
  const user = rows[0];
  if (!user || !(await bcrypt.compare(password, user.password))) {
    throw new ApiError(401, "Email atau password salah");
  }

  const safeUser: AuthenticatedUser = {
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role as UserRole,
  };
  res.status(200).json({
    success: true,
    message: "Login berhasil",
    data: { user: publicUser(safeUser), token: createAccessToken(safeUser) },
  });
};

export const currentUser: RequestHandler = (req, res) => {
  if (!req.user) {
    throw new ApiError(401, "Autentikasi diperlukan");
  }
  res.status(200).json({ success: true, message: "Profil pengguna", data: { user: publicUser(req.user) } });
};