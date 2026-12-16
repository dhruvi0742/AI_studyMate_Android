import express from "express";
import multer from "multer";
import fs from "fs";
import path from "path";

import {
  getVoiceNotes,
  getVoiceNoteStats,
  uploadVoiceNote,
  streamVoiceNoteAudio,
  getVoiceNote,
  renameVoiceNote,
  toggleFavorite,
  togglePin,
  updateListeningTime,
  deleteVoiceNote,
} from "../controllers/voiceNoteController.js";

import { protect } from "../middleware/authMiddleware.js";

const router = express.Router();

const uploadDirectory = path.join(
  process.cwd(),
  "uploads",
  "voice-notes"
);

if (!fs.existsSync(uploadDirectory)) {
  fs.mkdirSync(uploadDirectory, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDirectory),
  filename: (req, file, cb) => {
    const extension = path.extname(file.originalname).toLowerCase() || ".webm";
    const filename = `voice-${Date.now()}-${Math.round(Math.random() * 1000000)}${extension}`;
    cb(null, filename);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 25 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    if (typeof file.mimetype === "string" && file.mimetype.startsWith("audio/")) {
      return cb(null, true);
    }
    return cb(new Error(`Only audio files are allowed. Received: ${file.mimetype || "unknown MIME type"}`));
  },
});

const handleAudioUpload = (req, res, next) => {
  upload.single("audio")(req, res, (error) => {
    if (error) {
      return res.status(error instanceof multer.MulterError ? 400 : 415).json({
        success: false,
        message: error.message || "Audio upload failed.",
      });
    }
    next();
  });
};

// All endpoints in this router require a valid Firebase ID token.
router.use(protect);

router.get("/", getVoiceNotes);
router.get("/stats", getVoiceNoteStats);
router.post("/upload", handleAudioUpload, uploadVoiceNote);

// This must be registered before the generic /:voiceNoteId route.
router.get("/:voiceNoteId/audio", streamVoiceNoteAudio);

router.patch("/:voiceNoteId/rename", renameVoiceNote);
router.patch("/:voiceNoteId/favorite", toggleFavorite);
router.patch("/:voiceNoteId/pin", togglePin);
router.patch("/:voiceNoteId/listening", updateListeningTime);
router.delete("/:voiceNoteId", deleteVoiceNote);
router.get("/:voiceNoteId", getVoiceNote);

export default router;
