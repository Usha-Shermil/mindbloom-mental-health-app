import mongoose from "mongoose";

// ─── Activity Sub-Schema ─────────────────────────
const activitySchema = new mongoose.Schema({
  type: {
    type: String,
    enum: ["breathing", "meditation", "journaling"],
    required: true
  },
  name: { type: String, required: true },      // e.g. "Box Breathing"
  durationMinutes: { type: Number, required: true },
  completed: { type: Boolean, default: false },
  completedAt: { type: Date }
}, { _id: false });

// ─── Day Sub-Schema ──────────────────────────────
const daySchema = new mongoose.Schema({
  dayNumber: { type: Number, required: true },  // 1–7
  activities: [activitySchema],
  totalMinutes: { type: Number, required: true },
  completed: { type: Boolean, default: false },
  completedAt: { type: Date }
}, { _id: false });

// ─── UserPlan Schema ─────────────────────────────
const userPlanSchema = new mongoose.Schema({
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "User",
    required: true
  },
  assessmentId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Assessment"
  },

  // ─── Plan classification ─────────────────────
  category: {
    type: String,
    enum: ["stress", "anxiety", "low_maintenance"],
    required: true
  },
  severity: {
    type: String,
    enum: ["high", "low"],
    required: true
  },

  // ─── Week tracking ───────────────────────────
  weekNumber: { type: Number, default: 1 },
  days: [daySchema],

  // ─── Completion metrics ──────────────────────
  completionRate: { type: Number, default: 0 },  // 0–100 %

  status: {
    type: String,
    enum: ["active", "completed", "paused"],
    default: "active"
  },
  createdAt: {
    type: Date,
    default: Date.now
  }
});

export default mongoose.model("UserPlan", userPlanSchema);
