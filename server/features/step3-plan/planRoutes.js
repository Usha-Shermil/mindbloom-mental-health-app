import express from "express";
import { protect } from "../../middleware/authMiddleware.js";
import {
  generatePlan,
  getActivePlan,
  completeDay,
  completeActivity,
  getPlanHistory
} from "./planController.js";

const router = express.Router();

// Generate a new personalised plan based on latest assessment
router.post("/generate", protect, generatePlan);

// Get the current active plan
router.get("/active", protect, getActivePlan);

// Mark an entire day as completed
router.put("/day/:dayNumber/complete", protect, completeDay);

// Mark a single activity within a day as completed
router.put("/day/:dayNumber/activity/:activityType/complete", protect, completeActivity);

// Get all plans (history)
router.get("/history", protect, getPlanHistory);

export default router;