import mongoose from "mongoose";

const voiceNoteSchema = new mongoose.Schema(
  {
    userId: {
      type: String,
      required: true,
      index: true,
    },

    title: {
      type: String,
      required: true,
      trim: true,
      maxlength: 150,
      default: "Untitled Recording",
    },

    category: {
      type: String,
      trim: true,
      default: "Other",
    },

    originalName: {
      type: String,
      default: "",
      trim: true,
    },

    // Relative API path. Audio is served only through an authenticated route.
    audioUrl: {
      type: String,
      required: true,
    },

    fileName: {
      type: String,
      default: "",
      select: false,
    },

    mimeType: {
      type: String,
      default: "audio/webm",
    },

    fileSize: {
      type: Number,
      default: 0,
    },

    duration: {
      type: Number,
      default: 0,
      min: 0,
    },

    transcript: {
      type: String,
      default: "",
    },

    // Kept separately: the generated answer must not overwrite the summary.
    answer: {
      type: String,
      default: "",
    },

    summary: {
      type: String,
      default: "",
    },

    keyPoints: {
      type: [String],
      default: [],
    },

    status: {
      type: String,
      enum: ["processing", "completed", "failed"],
      default: "processing",
      index: true,
    },

    errorMessage: {
      type: String,
      default: "",
    },

    isFavorite: {
      type: Boolean,
      default: false,
    },

    isPinned: {
      type: Boolean,
      default: false,
    },

    listeningSeconds: {
      type: Number,
      default: 0,
      min: 0,
    },
  },
  {
    timestamps: true,
  }
);

voiceNoteSchema.index({ userId: 1, createdAt: -1 });

const VoiceNote = mongoose.model("VoiceNote", voiceNoteSchema);

export default VoiceNote;
