
import fs from "fs";
import path from "path";

import User from "../models/User.js";
import { adminAuth } from "../config/firebaseAdmin.js";

// ==========================================
// FIND OR CREATE USER PROFILE
// ==========================================

const findOrCreateProfile = async (firebaseUID) => {
  let user = await User.findOne({ firebaseUID });

  if (user) {
    return user;
  }

  const firebaseUser = await adminAuth.getUser(firebaseUID);

  const email = firebaseUser.email?.toLowerCase();

  if (!email) {
    throw new Error("Firebase user email not found.");
  }

  // Check whether email already belongs to another account
  const existingEmailUser = await User.findOne({ email });

  if (existingEmailUser) {
    throw new Error("This email is already registered.");
  }

  user = await User.create({
    firebaseUID,
    name:
      firebaseUser.displayName ||
      email.split("@")[0],
    email,
    photoURL: firebaseUser.photoURL || "",
    phoneNumber: firebaseUser.phoneNumber || "",
    phoneVerified: Boolean(firebaseUser.phoneNumber),
    provider:
      firebaseUser.providerData?.[0]?.providerId || "password",
    lastLogin: new Date(),
  });

  return user;
};

// ==========================================
// GET CURRENT USER PROFILE
// ==========================================

export const getProfile = async (req, res) => {
  try {
    if (!req.user?.uid) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const user = await findOrCreateProfile(req.user.uid);

    return res.status(200).json({
      success: true,
      user,
    });
  } catch (error) {
    console.error("Get profile error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to fetch profile.",
    });
  }
};

// ==========================================
// UPDATE PROFILE NAME
// ==========================================

export const updateProfile = async (req, res) => {
  try {
    if (!req.user?.uid) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const { name } = req.body;

    if (typeof name !== "string" || !name.trim()) {
      return res.status(400).json({
        success: false,
        message: "Name is required.",
      });
    }

    const cleanName = name.trim();

    if (cleanName.length < 2 || cleanName.length > 50) {
      return res.status(400).json({
        success: false,
        message: "Name must contain 2 to 50 characters.",
      });
    }

    const user = await findOrCreateProfile(req.user.uid);

    await adminAuth.updateUser(req.user.uid, {
      displayName: cleanName,
    });

    user.name = cleanName;
    await user.save();

    return res.status(200).json({
      success: true,
      message: "Profile updated successfully.",
      user,
    });
  } catch (error) {
    console.error("Update profile error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to update profile.",
    });
  }
};

// ==========================================
// UPLOAD PROFILE PHOTO
// ==========================================

export const uploadProfilePhoto = async (req, res) => {
  try {
    if (!req.user?.uid) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: "Please select a valid profile photo.",
      });
    }

    const user = await findOrCreateProfile(req.user.uid);

    const photoURL =
      `${req.protocol}://${req.get("host")}/uploads/profiles/${req.file.filename}`;

    // Update Firebase first
    await adminAuth.updateUser(req.user.uid, {
      photoURL,
    });

    user.photoURL = photoURL;
    await user.save();

    return res.status(200).json({
      success: true,
      message: "Profile photo uploaded successfully.",
      photoURL,
      user,
    });
  } catch (error) {
    console.error("Profile photo upload error:", error);

    if (req.file?.path && fs.existsSync(req.file.path)) {
      fs.unlinkSync(req.file.path);
    }

    return res.status(500).json({
      success: false,
      message: "Failed to upload profile photo.",
    });
  }
};

// ==========================================
// DELETE PROFILE PHOTO
// ==========================================

export const deleteProfilePhoto = async (req, res) => {
  try {
    if (!req.user?.uid) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const user = await User.findOne({
      firebaseUID: req.user.uid,
    });

    if (!user) {
      return res.status(404).json({
        success: false,
        message: "User profile not found.",
      });
    }

    const oldPhotoURL = user.photoURL;

    await adminAuth.updateUser(req.user.uid, {
      photoURL: null,
    });

    user.photoURL = "";
    await user.save();

    // Delete only files inside our profile uploads folder
    if (oldPhotoURL) {
      try {
        const previousUrl = new URL(oldPhotoURL);

        if (previousUrl.pathname.startsWith("/uploads/profiles/")) {
          const oldFile = path.resolve(
            process.cwd(),
            `.${previousUrl.pathname}`
          );

          const uploadDirectory = path.resolve(
            process.cwd(),
            "uploads/profiles"
          );

          if (
            oldFile.startsWith(uploadDirectory + path.sep) &&
            fs.existsSync(oldFile)
          ) {
            fs.unlinkSync(oldFile);
          }
        }
      } catch (fileError) {
        console.log("Old profile photo cleanup skipped.");
      }
    }

    return res.status(200).json({
      success: true,
      message: "Profile photo removed successfully.",
      user,
    });
  } catch (error) {
    console.error("Delete profile photo error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to remove profile photo.",
    });
  }
};
