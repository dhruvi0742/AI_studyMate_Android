
import express from "express";

import authMiddleware from "../middleware/authMiddleware.js";
import upload from "../middleware/profileUpload.js";

import {
  getProfile,
  updateProfile,
  uploadProfilePhoto,
  deleteProfilePhoto,
} from "../controllers/profileController.js";

const router = express.Router();

// Get current user profile
router.get("/", authMiddleware, getProfile);

// Update profile name
router.put("/", authMiddleware, updateProfile);

// Upload profile photo
router.post(
  "/photo",
  authMiddleware,
  upload.single("photo"),
  uploadProfilePhoto
);

// Delete profile photo
router.delete(
  "/photo",
  authMiddleware,
  deleteProfilePhoto
);

export default router;
