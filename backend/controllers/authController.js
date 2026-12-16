
import { adminAuth } from "../config/firebaseAdmin.js";
import User from "../models/User.js";

export const syncFirebaseUser = async (req, res) => {
  try {
    const { idToken } = req.body;

    if (!idToken) {
      return res.status(400).json({
        success: false,
        message: "Firebase ID token is required.",
      });
    }

    // 1. Verify Firebase ID Token
    const decodedToken = await adminAuth.verifyIdToken(idToken);

    const uid = decodedToken.uid;

    const email = decodedToken.email
      ? decodedToken.email.trim().toLowerCase()
      : "";

    const name =
      decodedToken.name ||
      (email ? email.split("@")[0] : "") ||
      decodedToken.phone_number ||
      "Student";

    const photoURL = decodedToken.picture || "";
    const phoneNumber = decodedToken.phone_number || "";

    // 2. Identify Provider
    const firebaseProvider =
      decodedToken.firebase?.sign_in_provider;

    let provider = "unknown";

    if (firebaseProvider === "google.com") {
      provider = "google";
    } else if (firebaseProvider === "password") {
      provider = "email";
    } else if (firebaseProvider === "phone") {
      provider = "phone";
    }

    // 3. Read Admin Emails from .env
    const adminEmails = (
      process.env.ADMIN_EMAILS || ""
    )
      .split(",")
      .map((item) => item.trim().toLowerCase())
      .filter(Boolean);

    const isAdmin = adminEmails.includes(email);

    // 4. Debug Logs
    console.log("\n========== ADMIN DEBUG ==========");
    console.log("Firebase Email:", email);
    console.log("Configured Admin Emails:", adminEmails);
    console.log("Is Admin:", isAdmin);
    console.log("Firebase UID:", uid);
    console.log("=================================\n");

    // 5. Find Existing User
    let user = await User.findOne({
      firebaseUID: uid,
    });

    if (!user && email) {
      user = await User.findOne({ email });
    }

    // 6. Prepare User Data
    const userData = {
      firebaseUID: uid,
      name,
      photoURL,
      phoneNumber,
      provider,
      lastLogin: new Date(),
    };

    if (email) {
      userData.email = email;
    }

    // 7. Create or Update User
    if (!user) {
      user = await User.create({
        ...userData,
        role: isAdmin ? "admin" : "student",
        isActive: true,
        phoneVerified: Boolean(phoneNumber),
      });
    } else {
      user.firebaseUID = uid;
      user.name = name;
      user.photoURL = photoURL || user.photoURL;
      user.phoneNumber = phoneNumber || user.phoneNumber;
      user.provider = provider;
      user.lastLogin = new Date();

      if (email) {
        user.email = email;
      }

      if (phoneNumber) {
        user.phoneVerified = true;
      }

      // Promote allowlisted email to Admin
      if (isAdmin) {
        user.role = "admin";
      }

      await user.save();
    }

    // 8. Check Active Status
    if (!user.isActive) {
      return res.status(403).json({
        success: false,
        message: "Your account has been deactivated.",
      });
    }

    // 9. Final Role Logs
    console.log("========== SYNC RESULT ==========");
    console.log("Email:", user.email);
    console.log("Role:", user.role);
    console.log("Active:", user.isActive);
    console.log("Provider:", user.provider);
    console.log("=================================\n");

    // 10. Send Response
    return res.status(200).json({
      success: true,
      message: "User synchronized successfully.",
      user: {
        id: user._id,
        firebaseUID: user.firebaseUID,
        name: user.name,
        email: user.email || "",
        photoURL: user.photoURL,
        phoneNumber: user.phoneNumber,
        phoneVerified: user.phoneVerified,
        role: user.role,
        provider: user.provider,
        isActive: user.isActive,
        lastLogin: user.lastLogin,
        createdAt: user.createdAt,
        updatedAt: user.updatedAt,
      },
    });

  } catch (error) {
    console.error("Firebase MongoDB Sync Error:", error);

    if (error.code === 11000) {
      return res.status(409).json({
        success: false,
        message: "Email or Firebase account already exists.",
      });
    }

    return res.status(401).json({
      success: false,
      message: error.message || "User synchronization failed.",
    });
  }
};
