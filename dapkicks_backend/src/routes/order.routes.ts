import { Router } from "express";
import {
  createOrder,
  getOrder,
  listOrders,
  updateOrderStatus,
} from "../controllers/order.controller";
import { authenticate } from "../middleware/auth.middleware";
import { requireRole } from "../middleware/role.middleware";

const router = Router();

router.post("/", authenticate, requireRole("customer"), createOrder);
router.get("/", authenticate, listOrders);
router.get("/:id", authenticate, getOrder);
router.patch("/:id/status", authenticate, requireRole("admin"), updateOrderStatus);

export default router;