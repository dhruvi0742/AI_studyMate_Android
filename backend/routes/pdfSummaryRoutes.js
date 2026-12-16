
import express from "express";
import multer from "multer";

import { protect } from "../middleware/authMiddleware.js";

import {
  uploadAndSummarizePdf,
  getPdfSummaries,
  getPdfStats,
  getPdfSummary,
  deletePdfSummary,
} from "../controllers/pdfSummaryController.js";

const router = express.Router();

// ==========================================
// MULTER CONFIGURATION
// ==========================================

const MAX_PDF_SIZE = 20 * 1024 * 1024; // 20 MB

const storage = multer.memoryStorage();

const upload = multer({
  storage,

  limits: {
    fileSize: MAX_PDF_SIZE,
  },

  fileFilter: (req, file, cb) => {
    const isPdfExtension = file.originalname
      .toLowerCase()
      .endsWith(".pdf");

    const allowedMimeTypes = [
      "application/pdf",
      "application/octet-stream",
      "application/x-pdf",
    ];

    const isAllowedMimeType = allowedMimeTypes.includes(
      file.mimetype
    );

    if (isPdfExtension && isAllowedMimeType) {
      return cb(null, true);
    }

    return cb(new Error("Only PDF files are allowed."));
  },
});

// ==========================================
// PDF CONTENT VALIDATION
// ==========================================

const validatePdfContent = (req, res, next) => {
  if (!req.file) {
    return res.status(400).json({
      success: false,
      message: "Please select a PDF file.",
    });
  }

  if (req.file.size > MAX_PDF_SIZE) {
    return res.status(413).json({
      success: false,
      message: "PDF size must not exceed 20 MB.",
    });
  }

  const buffer = req.file.buffer;

  if (!buffer || buffer.length < 5) {
    return res.status(400).json({
      success: false,
      message: "Invalid or empty PDF file.",
    });
  }

  const signature = buffer
    .subarray(0, 5)
    .toString("ascii");

  if (signature !== "%PDF-") {
    return res.status(400).json({
      success: false,
      message: "The selected file is not a valid PDF.",
    });
  }

  next();
};

// ==========================================
// FIREBASE AUTHENTICATION
// ==========================================

router.use(protect);

// ==========================================
// UPLOAD AND SUMMARIZE PDF
// POST /api/pdf/upload
// ==========================================

router.post(
  "/upload",
  upload.single("pdf"),
  validatePdfContent,
  uploadAndSummarizePdf
);

// ==========================================
// GET ALL PDF SUMMARIES
// GET /api/pdf
// ==========================================

router.get("/", getPdfSummaries);

// ==========================================
// GET PDF STATISTICS
// GET /api/pdf/stats
// ==========================================

router.get("/stats", getPdfStats);

// ==========================================
// GET SINGLE PDF SUMMARY
// GET /api/pdf/:pdfId
// ==========================================

router.get("/:pdfId", getPdfSummary);

// ==========================================
// DELETE PDF SUMMARY
// DELETE /api/pdf/:pdfId
// ==========================================

router.delete("/:pdfId", deletePdfSummary);

// ==========================================
// UPLOAD ERROR HANDLER
// ==========================================

router.use((error, req, res, next) => {
  console.error("PDF Upload Error:", error.message);

  if (error instanceof multer.MulterError) {
    if (error.code === "LIMIT_FILE_SIZE") {
      return res.status(413).json({
        success: false,
        message: "PDF size must not exceed 20 MB.",
      });
    }

    return res.status(400).json({
      success: false,
      message: error.message,
    });
  }

  if (error.message === "Only PDF files are allowed.") {
    return res.status(400).json({
      success: false,
      message: error.message,
    });
  }

  return res.status(500).json({
    success: false,
    message: "PDF upload failed. Please try again.",
  });
});

export default router;
