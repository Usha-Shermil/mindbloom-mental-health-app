import Assessment   from "../step1-assessment/Assessment.js";
import Symptom      from "../step1-assessment/Symptom.js";
import DailyCheckIn from "../step4-progress/DailyCheckIn.js";
import UserPlan     from "../step3-plan/UserPlan.js";

// ─── Normalizers ─────────────────────────────────────────────────────────────

function normalizeAssessment(doc) {
  let title, icon, color;

  if (doc.type === "PHQ9") {
    title = "PHQ-9 Assessment";
    icon  = "assignment";
    color = "#6C63FF";
  } else if (doc.type === "GAD7") {
    title = "GAD-7 Assessment";
    icon  = "assignment";
    color = "#6C63FF";
  } else {
    title = "Quick Assessment";
    icon  = "flash_on";
    color = "#A78BFA";
  }

  const subtitle =
    doc.type === "quick"
      ? `Issue: ${doc.possibleIssue || "unknown"} • Risk: ${doc.riskLevel}`
      : `Score: ${doc.score} • Risk: ${doc.riskLevel}`;

  return {
    id:        doc._id.toString(),
    type:      "assessment",
    title,
    subtitle,
    timestamp: doc.createdAt.toISOString(),
    icon,
    color,
    metadata: {
      type:         doc.type,
      score:        doc.score,
      riskLevel:    doc.riskLevel,
      possibleIssue: doc.possibleIssue
    }
  };
}

function normalizeSymptom(doc) {
  return {
    id:        doc._id.toString(),
    type:      "symptom",
    title:     "Symptom Check",
    subtitle:  `${doc.detectedIssue || "general"} detected • ${doc.riskLevel} risk`,
    timestamp: doc.createdAt.toISOString(),
    icon:      "monitor_heart",
    color:     "#F59E0B",
    metadata: {
      detectedIssue: doc.detectedIssue,
      riskLevel:     doc.riskLevel,
      keywords:      doc.keywords
    }
  };
}

function normalizeCheckIn(doc) {
  return {
    id:        doc._id.toString(),
    type:      "checkin",
    title:     "Daily Check-In",
    subtitle:  `Mood: ${doc.mood} • Stress: ${doc.stressLevel}/10`,
    timestamp: doc.date.toISOString(),
    icon:      "self_improvement",
    color:     "#10B981",
    metadata: {
      mood:       doc.mood,
      sleepHours: doc.sleepHours,
      stressLevel: doc.stressLevel,
      exercised:  doc.exercised,
      meditated:  doc.meditated
    }
  };
}

function normalizePlan(doc) {
  let title, icon, color;

  if (doc.status === "completed") {
    title = "Wellness Plan Completed";
    icon  = "emoji_events";
    color = "#F472B6";
  } else if (doc.status === "paused") {
    title = "Wellness Plan Paused";
    icon  = "pause_circle";
    color = "#9CA3AF";
  } else {
    title = "Wellness Plan Started";
    icon  = "spa";
    color = "#3B82F6";
  }

  const categoryLabel = (doc.category || "").replace("_", " ");
  const subtitle =
    doc.status === "completed"
      ? `${doc.completionRate}% completion • ${categoryLabel}`
      : doc.status === "paused"
      ? `${categoryLabel} plan • ${doc.completionRate}% done`
      : `${categoryLabel} plan • ${doc.severity} intensity`;

  return {
    id:        doc._id.toString(),
    type:      "plan",
    title,
    subtitle,
    timestamp: doc.createdAt.toISOString(),
    icon,
    color,
    metadata: {
      category:       doc.category,
      severity:       doc.severity,
      completionRate: doc.completionRate,
      status:         doc.status,
      weekNumber:     doc.weekNumber
    }
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/activity/recent
// ─────────────────────────────────────────────────────────────────────────────
export const getRecentActivity = async (req, res) => {
  try {
    const userId = req.user._id;
    const limit  = Math.max(1, parseInt(req.query.limit) || 20);
    const page   = Math.max(1, parseInt(req.query.page)  || 1);
    const fetchN = limit * 3; // over-fetch so merged result has enough items

    // 1. Parallel queries across all four collections
    const [assessments, symptoms, checkIns, plans] = await Promise.all([
      Assessment.find({ userId }).sort({ createdAt: -1 }).limit(fetchN),
      Symptom.find({ userId }).sort({ createdAt: -1 }).limit(fetchN),
      DailyCheckIn.find({ userId }).sort({ date: -1 }).limit(fetchN),
      UserPlan.find({ userId }).sort({ createdAt: -1 }).limit(fetchN)
    ]);

    // 2. Normalize into unified shape
    const normalizedAssessments = assessments.map(normalizeAssessment);
    const normalizedSymptoms    = symptoms.map(normalizeSymptom);
    const normalizedCheckIns    = checkIns.map(normalizeCheckIn);
    const normalizedPlans       = plans.map(normalizePlan);

    // 3. Merge & sort descending by timestamp
    const all = [
      ...normalizedAssessments,
      ...normalizedSymptoms,
      ...normalizedCheckIns,
      ...normalizedPlans
    ].sort((a, b) => new Date(b.timestamp) - new Date(a.timestamp));

    // 4. Paginate
    const total      = all.length;
    const totalPages = total === 0 ? 0 : Math.ceil(total / limit);
    const skip       = (page - 1) * limit;
    const activities = all.slice(skip, skip + limit);

    res.json({
      success: true,
      page,
      limit,
      total,
      totalPages,
      activities
    });

  } catch (error) {
    console.error("Activity Feed Error:", error.message);
    res.status(500).json({ success: false, message: error.message });
  }
};
