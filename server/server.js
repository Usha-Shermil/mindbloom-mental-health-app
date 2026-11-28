import express from "express";
import dotenv from "dotenv";
import cors from "cors";
import connectDB from "./config/db.js";

import authRoutes from "./routes/authRoutes.js";
import assessmentRoutes from "./features/step1-assessment/assessmentRoutes.js";
import symptomRoutes from "./features/step1-assessment/symptomRoutes.js";
import checkInRoutes from "./features/step4-progress/checkInRoutes.js";
import progressRoutes from "./features/step4-progress/progressRoutes.js";
import chatRoutes from "./routes/chatRoutes.js";
import moodRoutes from "./routes/moodRoutes.js";
import planRoutes from "./features/step3-plan/planRoutes.js";
import behaviorRoutes from "./features/step2-behavior/behaviorRoutes.js";
import userRoutes from "./routes/userRoutes.js";
import activityRoutes from "./features/activity/activityRoutes.js";

dotenv.config();
connectDB();

const app = express();

app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'PUT', 'DELETE'],
  allowedHeaders: ['Content-Type', 'Authorization']
}));

app.use((req, res, next) => {
  res.header('Access-Control-Allow-Origin', '*');
  res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  next();
});

app.use(express.json());

// Request logger middleware
app.use((req, res, next) => {
  const start = Date.now();
  const reqBody = req.body && Object.keys(req.body).length ? JSON.stringify(req.body) : "None";

  const oldWrite = res.write;
  const oldEnd = res.end;
  const chunks = [];

  res.write = function (chunk, ...args) {
    if (chunk) chunks.push(Buffer.from(chunk));
    return oldWrite.apply(res, [chunk, ...args]);
  };

  res.end = function (chunk, ...args) {
    if (chunk) chunks.push(Buffer.from(chunk));
    const responseBody = Buffer.concat(chunks).toString("utf8");
    const duration = Date.now() - start;

    console.log(`📡 [${new Date().toISOString()}] ${req.method} ${req.originalUrl} - Status: ${res.statusCode} (${duration}ms)`);
    console.log(`   📥 Request Body:  ${reqBody}`);
    console.log(`   📤 Response Body: ${responseBody.length > 500 ? responseBody.substring(0, 500) + "... [truncated]" : responseBody || "None"}`);
    console.log(`   --------------------------------------------------------------------------------`);

    return oldEnd.apply(res, [chunk, ...args]);
  };

  next();
});

app.use("/api/auth", authRoutes);
app.use("/api/assessment", assessmentRoutes);
app.use("/api/symptom", symptomRoutes);
app.use("/api/checkin", checkInRoutes);
app.use("/api/progress", progressRoutes);
app.use("/api/chat", chatRoutes);
app.use("/api/mood", moodRoutes);
app.use("/api/plan", planRoutes);
app.use("/api/behavior", behaviorRoutes);
app.use("/api/user", userRoutes);
app.use("/api/activity", activityRoutes);

app.get("/", (req, res) => {
  res.send("🌱 MindBloom API is running!");
});

app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ message: err.message });
});

// ✅ This was missing!
const PORT = process.env.PORT || 5000;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`✅ Server running on port ${PORT}`);
});