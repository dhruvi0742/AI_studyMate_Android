
import mongoose from "mongoose";

const quizAttemptSchema = new mongoose.Schema(
  {
    firebaseUid: {
      type: String,
      required: true,
      index: true
    },
    category: {
      type: String,
      required: true,
      enum: [
  "Aptitude",
  "Logical Reasoning",
  "English",
  "Computer Knowledge",
  "General Knowledge",
  "Resume-Based"
]
    },
    score: {
      type: Number,
      required: true,
      min: 0
    },
    totalQuestions: {
      type: Number,
      required: true,
      min: 1
    },
    percentage: {
      type: Number,
      required: true,
      min: 0,
      max: 100
    },
    completedAt: {
      type: Date,
      default: Date.now
    }
  },
  {
    timestamps: true
  }
);

export default mongoose.model("QuizAttempt", quizAttemptSchema);
