
import express from "express";

import {
  getStudyTasks,
  getStudyStats,
  createStudyTask,
  updateStudyTask,
  completeStudyTask,
  rescheduleStudyTask,
  deleteStudyTask,
  generateAIStudyPlan,
  showEmailCompletionPage,
  completeTaskFromEmail,
} from "../controllers/studyPlannerController.js";

import authMiddleware from "../middleware/authMiddleware.js";

const router = express.Router();

/* =========================================================
   EMAIL COMPLETION ROUTES

   These routes use a secure, expiring token.
   Firebase authentication is not required.
========================================================= */

// Show confirmation page (GET does not complete the task)
router.get(
  "/email-complete",
  showEmailCompletionPage
);

// Complete task only after confirmation form submission
router.post(
  "/email-complete",
  express.urlencoded({ extended: false }),
  completeTaskFromEmail
);

/* =========================================================
   PROTECTED STUDY PLANNER ROUTES
========================================================= */

// Study statistics
router.get(
  "/stats",
  authMiddleware,
  getStudyStats
);

// Get all study tasks
router.get(
  "/",
  authMiddleware,
  getStudyTasks
);

// Create study task
router.post(
  "/",
  authMiddleware,
  createStudyTask
);

// Generate AI study plan
router.post(
  "/ai-plan",
  authMiddleware,
  generateAIStudyPlan
);

// Update study task
router.put(
  "/:id",
  authMiddleware,
  updateStudyTask
);

// Mark task as completed
router.patch(
  "/:id/complete",
  authMiddleware,
  completeStudyTask
);

// Reschedule study task
router.patch(
  "/:id/reschedule",
  authMiddleware,
  rescheduleStudyTask
);

// Delete study task
router.delete(
  "/:id",
  authMiddleware,
  deleteStudyTask
);

export default router;
