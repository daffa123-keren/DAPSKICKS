import { Router } from "express";
import {
  createProduct,
  deleteProduct,
  getProduct,
  listProducts,
  updateProduct,
} from "../controllers/product.controller";
import { authenticate } from "../middleware/auth.middleware";
import { requireRole } from "../middleware/role.middleware";
import { productImageUpload } from "../middleware/upload.middleware";

const router = Router();

router.get("/", listProducts);
router.get("/:id", getProduct);
router.post("/", authenticate, requireRole("admin"), productImageUpload.single("image"), createProduct);
router.put("/:id", authenticate, requireRole("admin"), productImageUpload.single("image"), updateProduct);
router.delete("/:id", authenticate, requireRole("admin"), deleteProduct);

export default router;