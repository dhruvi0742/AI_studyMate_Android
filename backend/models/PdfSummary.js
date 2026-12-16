
import mongoose from "mongoose";

// ==========================================
// TOPIC SUMMARY SCHEMA
// ==========================================

const topicSummarySchema = new mongoose.Schema(
  {
    topicNumber: {
      type: Number,
      required: true,
    },

    topicTitle: {
      type: String,
      required: true,
      trim: true,
    },

    summary: {
      type: String,
      default: "",
    },

    importantPoints: {
      type: [String],
      default: [],
    },

    keyTopics: {
      type: [String],
      default: [],
    },
  },
  { _id: false }
);

// ==========================================
// PDF SUMMARY SCHEMA
// ==========================================

const pdfSummarySchema = new mongoose.Schema(
  {
    userId: {
      type: String,
      required: true,
      index: true,
    },

    originalName: {
      type: String,
      required: true,
      trim: true,
    },

    fileSize: {
      type: Number,
      required: true,
    },

    pages: {
      type: Number,
      default: 0,
    },

    status: {
      type: String,
      enum: ["processing", "completed", "failed"],
      default: "processing",
      index: true,
    },

    summary: {
      type: String,
      default: "",
    },

    importantPoints: {
      type: [String],
      default: [],
    },

    keyTopics: {
      type: [String],
      default: [],
    },

    // Topic-wise notes
    topicSummaries: {
      type: [topicSummarySchema],
      default: [],
    },

    errorMessage: {
      type: String,
      default: "",
    },
  },
  {
    timestamps: true,
  }
);

pdfSummarySchema.index({
  userId: 1,
  createdAt: -1,
});

const PdfSummary = mongoose.model(
  "PdfSummary",
  pdfSummarySchema
);

export default PdfSummary;
