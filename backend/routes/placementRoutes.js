
import express from "express";
import multer from "multer";

import {
  generatePlacementQuestions,
  analyzeResume,
  generateResumeQuestions,
  generateResumeInterviewQuestions,
} from "../controllers/placementController.js";

import { protect } from "../middleware/authMiddleware.js";

const router = express.Router();

// Temporary PDF storage in memory
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 10 * 1024 * 1024,
  },
  fileFilter: (req, file, cb) => {
    const isPdf = file.originalname
      .toLowerCase()
      .endsWith(".pdf");

    const allowedMimeTypes = [
      "application/pdf",
      "application/octet-stream",
      "application/x-pdf",
    ];

    if (isPdf && allowedMimeTypes.includes(file.mimetype)) {
      return cb(null, true);
    }

    return cb(new Error("Only PDF files are allowed."));
  },
});

// Firebase authentication
router.use(protect);

// Existing category-based quiz
router.post("/questions", generatePlacementQuestions);

// Resume PDF analysis
router.post(
  "/resume/analyze",
  upload.single("resume"),
  (req, res, next) => {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: "Please select your resume PDF.",
      });
    }

    const signature = req.file.buffer
      .subarray(0, 5)
      .toString("ascii");

    if (signature !== "%PDF-") {
      return res.status(400).json({
        success: false,
        message: "Invalid PDF file.",
      });
    }

    next();
  },
  analyzeResume
);

// Resume-based MCQ quiz
router.post("/resume/mcq", generateResumeQuestions);

// Resume-based interview questions
router.post(
  "/resume/interview",
  generateResumeInterviewQuestions
);

// Placement upload error handler
router.use((error, req, res, next) => {
  console.error("Placement Upload Error:", error.message);

  if (error instanceof multer.MulterError) {
    return res.status(
      error.code === "LIMIT_FILE_SIZE" ? 413 : 400
    ).json({
      success: false,
      message: error.code === "LIMIT_FILE_SIZE"
        ? "Resume PDF must not exceed 10 MB."
        : error.message,
    });
  }

  return res.status(400).json({
    success: false,
    message: error.message || "Resume upload failed.",
  });
});

export default router;
