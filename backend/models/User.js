
import mongoose from "mongoose";

const userSchema = new mongoose.Schema(
  {
    firebaseUID: {
      type: String,
      required: true,
      unique: true,
      index: true,
      trim: true,
    },

    name: {
      type: String,
      required: true,
      trim: true,
      default: "Student",
    },

    // Email is optional for Phone OTP users
    email: {
      type: String,
      lowercase: true,
      trim: true,
      default: undefined,
    },

    photoURL: {
      type: String,
      default: "",
    },

    phoneNumber: {
      type: String,
      default: "",
      trim: true,
    },

    phoneVerified: {
      type: Boolean,
      default: false,
    },

    role: {
      type: String,
      enum: ["student", "admin"],
      default: "student",
    },

    provider: {
      type: String,
      enum: ["google", "email", "phone", "unknown"],
      default: "unknown",
    },

    isActive: {
      type: Boolean,
      default: true,
    },

    lastLogin: {
      type: Date,
      default: Date.now,
    },
  },
  {
    timestamps: true,
  }
);

// Unique email only when email exists
userSchema.index(
  { email: 1 },
  {
    unique: true,
    sparse: true,
  }
);

const User = mongoose.model("User", userSchema);

export default User;
