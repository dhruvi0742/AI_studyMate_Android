
import QuizAttempt from "../models/QuizAttempt.js";

// Save quiz attempt
export const saveQuizAttempt = async (req, res) => {
  try {
    console.log("\n========== QUIZ SAVE REQUEST ==========");

    // Get UID from verified Firebase token
    const firebaseUid = req.user?.uid;

    const {
      category,
      score,
      totalQuestions
    } = req.body;

    console.log("Authenticated UID:", firebaseUid);
    console.log("Received Data:", req.body);

    if (!firebaseUid || !category) {
      return res.status(400).json({
        success: false,
        message: "Authenticated user and category are required."
      });
    }

    // Validate allowed categories
  const allowedCategories = [
  "Aptitude",
  "Logical Reasoning",
  "English",
  "Computer Knowledge",
  "General Knowledge",
  "Resume-Based"
];

    if (!allowedCategories.includes(category)) {
      return res.status(400).json({
        success: false,
        message: "Invalid quiz category."
      });
    }

    // Validate score
    if (
      !Number.isInteger(score) ||
      !Number.isInteger(totalQuestions) ||
      totalQuestions < 1 ||
      score < 0 ||
      score > totalQuestions
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid quiz score."
      });
    }

    // Calculate percentage
    const percentage = Number(
      ((score / totalQuestions) * 100).toFixed(2)
    );

    // Save result using authenticated UID
    const attempt = await QuizAttempt.create({
      firebaseUid,
      category,
      score,
      totalQuestions,
      percentage
    });

    console.log("Quiz Saved Successfully!");
    console.log("Saved Document ID:", attempt._id);
    console.log("======================================\n");

    return res.status(201).json({
      success: true,
      message: "Quiz result saved successfully.",
      attempt
    });

  } catch (error) {
    console.error("Quiz Save Error:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to save quiz result."
    });
  }
};

// Get authenticated user's quiz history
export const getQuizHistory = async (req, res) => {
  try {
    // Never accept another user's UID from URL parameters
    const firebaseUid = req.user?.uid;

    if (!firebaseUid) {
      return res.status(401).json({
        success: false,
        message: "Authentication required."
      });
    }

    const history = await QuizAttempt.find({
      firebaseUid
    }).sort({ completedAt: -1 });

    return res.status(200).json({
      success: true,
      totalAttempts: history.length,
      history
    });

  } catch (error) {
    console.error("Quiz History Error:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to fetch quiz history."
    });
  }
};
