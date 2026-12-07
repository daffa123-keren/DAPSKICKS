import type { RequestHandler } from "express";
import jwt, { type SignOptions } from "jsonwebtoken";
import { ApiError } from "./error.middleware";
import type { AuthenticatedUser } from "../types/express";
import type { UserRole } from "../types/auth";

const jwtSecret = (): string => {
  const secret = process.env.JWT_SECRET;
  if (!secret || Buffer.byteLength(secret, "utf8") < 32) {
    throw new ApiError(500, "JWT_SECRET belum dikonfigurasi dengan aman");
  }
  return secret;
};

export const createAccessToken = (user: AuthenticatedUser): string => {
  const expiresIn = (process.env.JWT_EXPIRES_IN || "1d") as SignOptions["expiresIn"];
  return jwt.sign(
    { name: user.name, email: user.email, role: user.role },
    jwtSecret(),
    { subject: String(user.id), expiresIn },
  );
};

export const authenticate: RequestHandler = (req, _res, next) => {
  const authorization = req.header("authorization");
  if (!authorization || !authorization.startsWith("Bearer ")) {
    next(new ApiError(401, "Token autentikasi diperlukan"));
    return;
  }

  try {
    const payload = jwt.verify(authorization.slice(7), jwtSecret());
    if (
      typeof payload === "string" ||
      !payload.sub ||
      !/^\d+$/.test(payload.sub) ||
      (payload.role !== "admin" && payload.role !== "customer") ||
      typeof payload.name !== "string" ||
      typeof payload.email !== "string"
    ) {
      throw new ApiError(401, "Token autentikasi tidak valid");
    }

    req.user = {
      id: Number(payload.sub),
      name: payload.name,
      email: payload.email,
      role: payload.role as UserRole,
    };
    next();
  } catch (error) {
    next(error instanceof ApiError ? error : new ApiError(401, "Token autentikasi tidak valid atau kedaluwarsa"));
  }
};