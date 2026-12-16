
import { adminAuth } from "../config/firebaseAdmin.js";
import User from "../models/User.js";

/*
|--------------------------------------------------------------------------
| Firebase Authentication
|--------------------------------------------------------------------------
| Verifies Firebase ID token and attaches authenticated user to req.user.
*/

const authMiddleware = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization || "";

    if (!authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message: "Authentication required. Please provide a Firebase ID token.",
      });
    }

    const idToken = authHeader.slice(7).trim();

    if (!idToken) {
      return res.status(401).json({
        success: false,
        message: "Firebase ID token is missing.",
      });
    }

    const decodedToken = await adminAuth.verifyIdToken(idToken);

    req.user = {
      uid: decodedToken.uid,
      email: (decodedToken.email || "").trim().toLowerCase(),
      name:
        decodedToken.name ||
        decodedToken.email?.split("@")[0] ||
        "Student",
      picture: decodedToken.picture || "",
    };

    return next();
  } catch (error) {
    console.error(
      "[Authentication Error]:",
      error.code || "unknown",
      error.message
    );

    return res.status(401).json({
      success: false,
      message: "Invalid or expired authentication token.",
    });
  }
};

/*
|--------------------------------------------------------------------------
| Admin Authorization
|--------------------------------------------------------------------------
| Checks:
| 1. Firebase authentication
| 2. ADMIN_EMAILS / ADMIN_EMAIL allowlist
| 3. MongoDB admin role
| 4. Active account status
*/

export const adminOnly = async (req, res, next) => {
  try {
    if (!req.user?.uid || !req.user?.email) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const configuredEmails = (process.env.ADMIN_EMAILS || "")
      .split(/[;,]/)
      .map((email) =>
        email.trim().replace(/^['"]|['"]$/g, "").toLowerCase()
      )
      .filter(Boolean);

    const singleAdminEmail = (process.env.ADMIN_EMAIL || "")
      .trim()
      .replace(/^['"]|['"]$/g, "")
      .toLowerCase();

    const allowedEmails = new Set([
      ...configuredEmails,
      ...(singleAdminEmail ? [singleAdminEmail] : []),
    ]);

    if (!allowedEmails.has(req.user.email)) {
      return res.status(403).json({
        success: false,
        message: "Admin access denied. Your email is not authorized.",
      });
    }

    const adminUser = await User.findOne({
      firebaseUID: req.user.uid,
    }).select("firebaseUID email role isActive");

    if (!adminUser) {
      return res.status(403).json({
        success: false,
        message: "Admin account was not found in the database.",
      });
    }

    if (String(adminUser.role || "").toLowerCase() !== "admin") {
      return res.status(403).json({
        success: false,
        message: "Admin role is required.",
      });
    }

    if (adminUser.isActive !== true) {
      return res.status(403).json({
        success: false,
        message: "Your admin account is inactive.",
      });
    }

    req.user.role = "admin";
    req.user.mongoId = adminUser._id;

    return next();
  } catch (error) {
    console.error(
      "[Admin Authorization Error]:",
      error.message
    );

    return res.status(500).json({
      success: false,
      message: "Unable to verify admin permissions.",
    });
  }
};

/*
|--------------------------------------------------------------------------
| Exports
|--------------------------------------------------------------------------
*/

export const protect = authMiddleware;

export default authMiddleware;
