import type { RequestHandler } from "express";
import { ApiError } from "./error.middleware";
import type { UserRole } from "../types/auth";

export const requireRole = (...roles: UserRole[]): RequestHandler => (req, _res, next) => {
  if (!req.user) {
    next(new ApiError(401, "Autentikasi diperlukan"));
    return;
  }
  if (!roles.includes(req.user.role)) {
    next(new ApiError(403, "Anda tidak memiliki izin untuk mengakses fitur ini"));
    return;
  }
  next();
};