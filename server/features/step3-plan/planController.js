import Assessment from "../step1-assessment/Assessment.js";
import UserPlan from "./UserPlan.js";

// ─── Weekly plan templates (from design doc v3) ──────────────────────────────
//
// Shape: PLAN_TEMPLATES[category][severity] → Array of 7 day definitions.
// Each day: [ breathing, meditation, journaling ] with durations per severity.
//
// Severity durations:
//   stress/anxiety   HIGH → breathing 10 min, meditation 10 min, journaling 5 min
//   stress/anxiety   LOW  → breathing  5 min, meditation  5 min, journaling 5 min
//   low_maintenance  HIGH → breathing  7 min, meditation  7 min, journaling 5 min
//   low_maintenance  LOW  → breathing  5 min, meditation  5 min, journaling 3 min

const PLAN_TEMPLATES = {
  stress: {
    high: [
      { breathing: "Box Breathing",         meditation: "Body Scan",                    journaling: "Guided (stressed mood)" },
      { breathing: "4-7-8 Breathing",       meditation: "Progressive Muscle Relaxation",journaling: "Free Writing" },
      { breathing: "Resonant Breathing",    meditation: "Loving Kindness",              journaling: "Voice-to-Text" },
      { breathing: "Physiological Sigh",    meditation: "Open Monitoring",              journaling: "Guided (stressed mood)" },
      { breathing: "Alternate Nostril",     meditation: "Deep Meditation",              journaling: "Free Writing" },
      { breathing: "Straw Breath",          meditation: "5-4-3-2-1 Grounding",         journaling: "Voice-to-Text" },
      { breathing: "Box Breathing",         meditation: "Loving Kindness",              journaling: "Free Writing (weekly reflection)" }
    ],
    low: [
      { breathing: "Physiological Sigh",    meditation: "Open Monitoring",              journaling: "Free Writing" },
      { breathing: "Box Breathing",         meditation: "Deep Meditation",              journaling: "Guided" },
      { breathing: "4-7-8 Breathing",       meditation: "5-4-3-2-1 Grounding",         journaling: "Voice-to-Text" },
      { breathing: "Resonant Breathing",    meditation: "Loving Kindness",              journaling: "Free Writing" },
      { breathing: "Alternate Nostril",     meditation: "Body Scan",                    journaling: "Guided" },
      { breathing: "Straw Breath",          meditation: "Progressive Muscle Relaxation",journaling: "Voice-to-Text" },
      { breathing: "Physiological Sigh",    meditation: "Open Monitoring",              journaling: "Free Writing (reflection)" }
    ]
  },
  anxiety: {
    high: [
      { breathing: "Physiological Sigh",    meditation: "5-4-3-2-1 Grounding",         journaling: "Guided (anxious mood)" },
      { breathing: "Box Breathing",         meditation: "Body Scan",                    journaling: "Free Writing" },
      { breathing: "4-7-8 Breathing",       meditation: "Open Monitoring",              journaling: "Voice-to-Text" },
      { breathing: "Resonant Breathing",    meditation: "Loving Kindness",              journaling: "Guided (anxious mood)" },
      { breathing: "Alternate Nostril",     meditation: "Progressive Muscle Relaxation",journaling: "Free Writing" },
      { breathing: "Straw Breath",          meditation: "Deep Meditation",              journaling: "Voice-to-Text" },
      { breathing: "Physiological Sigh",    meditation: "5-4-3-2-1 Grounding",         journaling: "Guided (reflection)" }
    ],
    low: [
      { breathing: "4-7-8 Breathing",       meditation: "Open Monitoring",              journaling: "Voice-to-Text" },
      { breathing: "Resonant Breathing",    meditation: "Loving Kindness",              journaling: "Free Writing" },
      { breathing: "Straw Breath",          meditation: "Deep Meditation",              journaling: "Guided" },
      { breathing: "Box Breathing",         meditation: "5-4-3-2-1 Grounding",         journaling: "Free Writing" },
      { breathing: "Alternate Nostril",     meditation: "Body Scan",                    journaling: "Voice-to-Text" },
      { breathing: "Physiological Sigh",    meditation: "Progressive Muscle Relaxation",journaling: "Guided" },
      { breathing: "4-7-8 Breathing",       meditation: "Open Monitoring",              journaling: "Free Writing (reflection)" }
    ]
  },
  low_maintenance: {
    high: [
      { breathing: "Box Breathing",         meditation: "Loving Kindness",              journaling: "Free Writing" },
      { breathing: "Resonant Breathing",    meditation: "Open Monitoring",              journaling: "Guided" },
      { breathing: "4-7-8 Breathing",       meditation: "Body Scan",                    journaling: "Voice-to-Text" },
      { breathing: "Alternate Nostril",     meditation: "Deep Meditation",              journaling: "Free Writing" },
      { breathing: "Straw Breath",          meditation: "Progressive Muscle Relaxation",journaling: "Guided" },
      { breathing: "Physiological Sigh",    meditation: "5-4-3-2-1 Grounding",         journaling: "Voice-to-Text" },
      { breathing: "Box Breathing",         meditation: "Loving Kindness",              journaling: "Free Writing (reflection)" }
    ],
    low: [
      { breathing: "4-7-8 Breathing",       meditation: "Open Monitoring",              journaling: "Free Writing" },
      { breathing: "Box Breathing",         meditation: "Deep Meditation",              journaling: "Guided" },
      { breathing: "Resonant Breathing",    meditation: "5-4-3-2-1 Grounding",         journaling: "Voice-to-Text" },
      { breathing: "Alternate Nostril",     meditation: "Loving Kindness",              journaling: "Free Writing" },
      { breathing: "Straw Breath",          meditation: "Body Scan",                    journaling: "Guided" },
      { breathing: "Physiological Sigh",    meditation: "Progressive Muscle Relaxation",journaling: "Voice-to-Text" },
      { breathing: "4-7-8 Breathing",       meditation: "Open Monitoring",              journaling: "Free Writing (reflection)" }
    ]
  }
};

// ─── Duration lookup ─────────────────────────────────────────────────────────
const DURATIONS = {
  stress:          { high: { breathing: 10, meditation: 10, journaling: 5 }, low: { breathing: 5, meditation: 5, journaling: 5 } },
  anxiety:         { high: { breathing: 10, meditation: 10, journaling: 5 }, low: { breathing: 5, meditation: 5, journaling: 5 } },
  low_maintenance: { high: { breathing: 7,  meditation: 7,  journaling: 5 }, low: { breathing: 5, meditation: 5, journaling: 3 } }
};

// ─── Map assessment data → plan category + severity ─────────────────────────
function resolvePlanClassification(assessment) {
  const issue = (assessment.possibleIssue || "").toLowerCase();
  const risk  = (assessment.riskLevel    || "").toLowerCase();

  // Depression → no plan (hotline redirect)
  if (issue === "depression") {
    return { isDepression: true };
  }

  // Map possibleIssue → plan category
  let category;
  if (issue === "anxiety") {
    category = "anxiety";
  } else if (issue === "stress" || issue === "general") {
    category = "stress";
  } else {
    // PHQ9/GAD7 minimal/mild with no strong flag → low maintenance
    category = "low_maintenance";
  }

  // Map riskLevel → severity
  // minimal/mild → low,  moderate/severe → high
  const severity = (risk === "moderate" || risk === "severe") ? "high" : "low";

  return { isDepression: false, category, severity };
}

// ─── Build 7-day plan array from template ───────────────────────────────────
function buildDays(category, severity) {
  const template  = PLAN_TEMPLATES[category][severity];
  const durations = DURATIONS[category][severity];

  return template.map((dayTemplate, index) => ({
    dayNumber: index + 1,
    totalMinutes: durations.breathing + durations.meditation + durations.journaling,
    completed: false,
    activities: [
      { type: "breathing",   name: dayTemplate.breathing,  durationMinutes: durations.breathing,  completed: false },
      { type: "meditation",  name: dayTemplate.meditation, durationMinutes: durations.meditation, completed: false },
      { type: "journaling",  name: dayTemplate.journaling, durationMinutes: durations.journaling, completed: false }
    ]
  }));
}

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/plan/generate
// Reads the user's latest assessment, resolves the right plan, saves to DB.
// ─────────────────────────────────────────────────────────────────────────────
export const generatePlan = async (req, res) => {
  try {
    const userId = req.user._id;

    // 1. Get latest assessment
    const assessment = await Assessment.findOne({ userId }).sort({ createdAt: -1 });
    if (!assessment) {
      return res.status(404).json({
        success: false,
        message: "No assessment found. Please complete an assessment first."
      });
    }

    // 2. Resolve plan classification
    const classification = resolvePlanClassification(assessment);

    // 3. Depression short-circuit — no plan generated
    if (classification.isDepression) {
      return res.status(200).json({
        success: true,
        isDepression: true,
        message: "We care about you. Based on your assessment results, we strongly recommend speaking to a mental health professional.",
        hotline: {
          name: "Sumithrayo (Sri Lanka)",
          phone: "0800-123-456",
          website: "https://sumithrayo.org"
        },
        disclaimer: "This is not a medical diagnosis. Please reach out to a licensed professional immediately."
      });
    }

    const { category, severity } = classification;

    // 4. Deactivate any existing active plan for this user
    await UserPlan.updateMany({ userId, status: "active" }, { status: "paused" });

    // 5. Build and save the new plan
    const days = buildDays(category, severity);

    const plan = await UserPlan.create({
      userId,
      assessmentId: assessment._id,
      category,
      severity,
      weekNumber: 1,
      days,
      status: "active"
    });

    res.status(201).json({
      success: true,
      message: `Your personalised ${category.replace("_", " ")} plan (${severity} intensity) has been generated!`,
      plan
    });

  } catch (error) {
    console.error("Plan Generation Error:", error.message);
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/plan/active
// Returns the user's current active plan.
// ─────────────────────────────────────────────────────────────────────────────
export const getActivePlan = async (req, res) => {
  try {
    const userId = req.user._id;

    const plan = await UserPlan.findOne({ userId, status: "active" }).sort({ createdAt: -1 });
    if (!plan) {
      return res.status(404).json({ success: false, message: "No active plan found. Generate a plan first." });
    }

    res.json({ success: true, plan });

  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/plan/day/:dayNumber/complete
// Marks a full day (and all its activities) as completed.
// Also recalculates the overall completionRate.
// ─────────────────────────────────────────────────────────────────────────────
export const completeDay = async (req, res) => {
  try {
    const userId    = req.user._id;
    const dayNumber = parseInt(req.params.dayNumber, 10);

    const plan = await UserPlan.findOne({ userId, status: "active" }).sort({ createdAt: -1 });
    if (!plan) {
      return res.status(404).json({ success: false, message: "No active plan found." });
    }

    const day = plan.days.find(d => d.dayNumber === dayNumber);
    if (!day) {
      return res.status(404).json({ success: false, message: `Day ${dayNumber} not found in your plan.` });
    }

    // Mark all activities + the day itself complete
    day.activities.forEach(a => { a.completed = true; a.completedAt = new Date(); });
    day.completed   = true;
    day.completedAt = new Date();

    // Recalculate completion rate
    const completedDays = plan.days.filter(d => d.completed).length;
    plan.completionRate  = Math.round((completedDays / plan.days.length) * 100);

    // Auto-complete plan when all 7 days done
    if (completedDays === plan.days.length) {
      plan.status = "completed";
    }

    await plan.save();

    res.json({
      success: true,
      message: `Day ${dayNumber} completed! 🎉`,
      completionRate: plan.completionRate,
      planStatus: plan.status,
      plan
    });

  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/plan/day/:dayNumber/activity/:activityType/complete
// Marks a single activity (breathing/meditation/journaling) within a day done.
// ─────────────────────────────────────────────────────────────────────────────
export const completeActivity = async (req, res) => {
  try {
    const userId       = req.user._id;
    const dayNumber    = parseInt(req.params.dayNumber, 10);
    const activityType = req.params.activityType;

    const plan = await UserPlan.findOne({ userId, status: "active" }).sort({ createdAt: -1 });
    if (!plan) {
      return res.status(404).json({ success: false, message: "No active plan found." });
    }

    const day = plan.days.find(d => d.dayNumber === dayNumber);
    if (!day) {
      return res.status(404).json({ success: false, message: `Day ${dayNumber} not found.` });
    }

    const activity = day.activities.find(a => a.type === activityType);
    if (!activity) {
      return res.status(404).json({ success: false, message: `Activity "${activityType}" not found on day ${dayNumber}.` });
    }

    activity.completed   = true;
    activity.completedAt = new Date();

    // Auto-complete the day if all 3 activities are done
    if (day.activities.every(a => a.completed)) {
      day.completed   = true;
      day.completedAt = new Date();
      const completedDays  = plan.days.filter(d => d.completed).length;
      plan.completionRate   = Math.round((completedDays / plan.days.length) * 100);
      if (completedDays === plan.days.length) plan.status = "completed";
    }

    await plan.save();

    res.json({
      success: true,
      message: `${activityType} on day ${dayNumber} marked complete ✅`,
      day,
      completionRate: plan.completionRate
    });

  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/plan/history
// Returns all plans (active + past) for the user.
// ─────────────────────────────────────────────────────────────────────────────
export const getPlanHistory = async (req, res) => {
  try {
    const userId = req.user._id;
    const plans  = await UserPlan.find({ userId }).sort({ createdAt: -1 });
    res.json({ success: true, count: plans.length, plans });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};