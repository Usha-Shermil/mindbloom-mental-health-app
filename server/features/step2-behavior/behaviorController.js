import Assessment from "../step1-assessment/Assessment.js";
import DailyCheckIn from "../step4-progress/DailyCheckIn.js";
import { analyzeBehavior } from "./services/geminiService.js";

// @route POST /api/behavior/analyze
export const getBehavioralAnalysis = async (req, res) => {
  try {
    const userId = req.user._id;

    // 1. Fetch latest Assessment
    const latestAssessment = await Assessment.findOne({ userId })
      .sort({ createdAt: -1 });

    if (!latestAssessment) {
      return res.status(404).json({
        success: false,
        message: "No assessment found! Please do an assessment first!"
      });
    }

    // 2. Fetch last 7 days check-ins
    const sevenDaysAgo = new Date();
    sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);

    const checkInsRaw = await DailyCheckIn.find({
      userId,
      date: { $gte: sevenDaysAgo }
    }).sort({ date: -1 });

    const checkIns = checkInsRaw.map(c => ({
      mood: c.mood,
      sleepHours: c.sleepHours,
      screenTime: c.screenTime,
      stressLevel: c.stressLevel,
      exercised: c.exercised,
      meditated: c.meditated,
      notes: c.notes,
      date: c.date
    }));

    // 3. Perform Gemini analysis
    const analysis = await analyzeBehavior(latestAssessment, checkIns);

    res.json({
      success: true,
      analysis
    });

  } catch (error) {
    console.error("Behavioral Analysis Controller Error:", error.message);
    res.status(500).json({
      success: false,
      message: "Behavioral analysis failed",
      error: error.message
    });
  }
};
