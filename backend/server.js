
import "dotenv/config";
import express from "express";
import cors from "cors";

import connectDB from "./config/db.js";

// Existing API routes
import chatRoutes from "./routes/chatRoutes.js";
import pdfSummaryRoutes from "./routes/pdfSummaryRoutes.js";
import placementRoutes from "./routes/placementRoutes.js";
import quizRoutes from "./routes/quizRoutes.js";
import noteRoutes from "./routes/noteRoutes.js";
import studyPlannerRoutes from "./routes/studyPlannerRoutes.js";
import voiceNoteRoutes from "./routes/voiceNoteRoutes.js";
import profileRoutes from "./routes/profileRoutes.js";
import authRoutes from "./routes/authRoutes.js";

// Admin routes
import adminRoutes from "./routes/adminRoutes.js";

import { startReminderScheduler } from "./services/reminderService.js";

const app = express();

// ==========================================
// MIDDLEWARE
// ==========================================

app.use(cors());
app.use(express.json({ limit: "1mb" }));

// Uploaded files
app.use("/uploads", express.static("uploads"));

// ==========================================
// HEALTH CHECK
// ==========================================

app.get("/", (req, res) => {
  res.json({
    success: true,
    message: "AI StudyMate Backend is running!",
    database: "Local MongoDB",
    authentication: "Firebase Authentication Enabled!",
    adminPanel: "Enabled",
  });
});

// ==========================================
// API ROUTES
// ==========================================

app.use("/api/auth", authRoutes);
app.use("/api/chat", chatRoutes);
app.use("/api/pdf", pdfSummaryRoutes);
app.use("/api/placement", placementRoutes);
app.use("/api/quiz", quizRoutes);
app.use("/api/notes", noteRoutes);
app.use("/api/study-planner", studyPlannerRoutes);
app.use("/api/voice-notes", voiceNoteRoutes);
app.use("/api/profile", profileRoutes);

// Admin Panel API
app.use("/api/admin", adminRoutes);

// ==========================================
// SERVER
// ==========================================

const PORT = process.env.PORT || 5000;

const startServer = async () => {
  try {
    await connectDB();

    const server = app.listen(PORT, "0.0.0.0", () => {
      console.log("--------------------------------");
      console.log("AI StudyMate Backend Started!");
      console.log("MongoDB Connected!");
      console.log("Firebase Authentication Enabled!");
      console.log("All API Routes Enabled!");
      console.log("Admin Panel Routes Enabled!");
      console.log(`Server running on port ${PORT}`);
      console.log("--------------------------------");

      startReminderScheduler();
    });

    server.on("error", (error) => {
      console.error("HTTP Server Error:", error.message);
      process.exit(1);
    });
  } catch (error) {
    console.error("Server startup failed:", error.message);
    process.exit(1);
  }
};

startServer();
