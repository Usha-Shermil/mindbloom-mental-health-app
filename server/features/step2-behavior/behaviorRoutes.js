import express from "express";
import { getBehavioralAnalysis } from "./behaviorController.js";
import { protect } from "../../middleware/authMiddleware.js";

const router = express.Router();

router.post("/analyze", protect, getBehavioralAnalysis);

export default router;
