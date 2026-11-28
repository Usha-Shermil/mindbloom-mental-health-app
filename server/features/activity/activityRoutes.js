import express from "express";
import { protect } from "../../middleware/authMiddleware.js";
import { getRecentActivity } from "./activityController.js";

const router = express.Router();

// GET /api/activity/recent
router.get("/recent", protect, getRecentActivity);

export default router;
