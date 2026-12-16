
import express from "express";

import {
  generateNote,
  createNote,
  getNotes,
  getNote,
  updateNote,
  togglePin,
  toggleFavorite,
  deleteNote,
  getNoteStats,
} from "../controllers/noteController.js";

import { protect } from "../middleware/authMiddleware.js";

const router = express.Router();

// All Notes APIs require Firebase authentication.
router.use(protect);

// Generate AI Note
router.post("/generate", generateNote);

// Create Manual Note
router.post("/", createNote);

// Note Statistics
router.get("/stats", getNoteStats);

// Get All Notes
router.get("/", getNotes);

// Update Note
router.put("/:noteId", updateNote);

// Pin / Unpin
router.patch("/:noteId/pin", togglePin);

// Favorite / Unfavorite
router.patch("/:noteId/favorite", toggleFavorite);

// Delete Note
router.delete("/:noteId", deleteNote);

// Get Single Note
router.get("/:noteId", getNote);

export default router;
