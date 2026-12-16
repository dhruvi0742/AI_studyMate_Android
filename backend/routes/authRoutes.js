
import express from "express";

import {
  syncFirebaseUser,
} from "../controllers/authController.js";

const router = express.Router();

// Google + Email + Phone OTP
router.post("/sync", syncFirebaseUser);

export default router;
