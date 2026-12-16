
import express from "express";

import {
  saveQuizAttempt,
  getQuizHistory
} from "../controllers/quizController.js";

import { protect } from "../middleware/authMiddleware.js";

const router = express.Router();

// Firebase authentication required
router.use(protect);

// Save quiz result
router.post("/save", saveQuizAttempt);

// Get logged-in user's quiz history
router.get("/history", getQuizHistory);

export default router;
