import { Router } from "express";
import {
  createCategory,
  deleteCategory,
  getCategory,
  listCategories,
  updateCategory,
} from "../controllers/category.controller";
import { authenticate } from "../middleware/auth.middleware";
import { requireRole } from "../middleware/role.middleware";

const router = Router();

router.get("/", listCategories);
router.get("/:id", getCategory);
router.post("/", authenticate, requireRole("admin"), createCategory);
router.put("/:id", authenticate, requireRole("admin"), updateCategory);
router.delete("/:id", authenticate, requireRole("admin"), deleteCategory);

export default router;