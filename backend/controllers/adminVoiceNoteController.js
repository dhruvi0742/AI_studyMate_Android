
import mongoose from "mongoose";
import fs from "node:fs/promises";
import path from "node:path";

import VoiceNote from "../models/VoiceNote.js";
import User from "../models/User.js";

const DEFAULT_LIMIT = 8;
const MAX_LIMIT = 50;

// Get route ID from either :noteId or :voiceNoteId.
function getVoiceNoteId(req) {
  return String(
    req.params.voiceNoteId || req.params.noteId || ""
  ).trim();
}

// Validate MongoDB ObjectId.
function isValidVoiceNoteId(id) {
  return (
    typeof id === "string" &&
    mongoose.Types.ObjectId.isValid(id) &&
    String(new mongoose.Types.ObjectId(id)) === id
  );
}

// Pagination helper.
function positiveInt(value, fallback, max = Number.MAX_SAFE_INTEGER) {
  const parsed = Number.parseInt(value, 10);

  if (!Number.isFinite(parsed) || parsed < 1) {
    return fallback;
  }

  return Math.min(parsed, max);
}

// Escape special characters in search.
function escapeRegex(value = "") {
  return String(value).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

// Get Monday of current week.
function startOfCurrentWeek(now = new Date()) {
  const start = new Date(now);

  start.setHours(0, 0, 0, 0);

  const mondayOffset = (start.getDay() + 6) % 7;

  start.setDate(start.getDate() - mondayOffset);

  return start;
}

// Format voice note data for frontend.
function publicVoiceNote(row, userByUid) {
  const uid = String(row.userId || "");
  const owner = userByUid.get(uid);

  return {
    id: String(row._id),
    userId: uid,

    studentName: owner?.name || "User record not found",
    studentEmail: owner?.email || "",
    studentPhotoURL: owner?.photoURL || "",

    title: String(row.title || "Untitled recording"),
    category: String(row.category || "Other"),

    originalName: String(row.originalName || ""),
    audioUrl: String(row.audioUrl || ""),
    mimeType: String(row.mimeType || "audio/webm"),

    fileSize: Number(row.fileSize || 0),

    durationSeconds: Math.max(
      0,
      Number(row.duration || 0)
    ),

    listeningSeconds: Math.max(
      0,
      Number(row.listeningSeconds || 0)
    ),

    status: String(row.status || "processing"),

    isFavorite: Boolean(row.isFavorite),
    isPinned: Boolean(row.isPinned),

    hasTranscript: Boolean(
      String(row.transcript || "").trim()
    ),

    hasSummary: Boolean(
      String(row.summary || "").trim()
    ),

    createdAt: row.createdAt || null,
    updatedAt: row.updatedAt || null,
  };
}

// Find student information using Firebase UID.
async function findUsersByVoiceNotes(rows) {
  const uids = [
    ...new Set(
      rows
        .map((row) => String(row.userId || ""))
        .filter(Boolean)
    ),
  ];

  if (!uids.length) {
    return new Map();
  }

  const users = await User.find({
    firebaseUID: { $in: uids },
  })
    .select("firebaseUID name email photoURL role isActive")
    .lean();

  return new Map(
    users.map((user) => [
      String(user.firebaseUID),
      user,
    ])
  );
}

/**
 * GET /api/admin/voice-notes
 *
 * Query:
 * page, limit, search, status
 */
export async function getAdminVoiceNotes(req, res) {
  try {
    const page = positiveInt(req.query.page, 1);

    const limit = positiveInt(
      req.query.limit,
      DEFAULT_LIMIT,
      MAX_LIMIT
    );

    const search = String(
      req.query.search || ""
    )
      .trim()
      .slice(0, 100);

    const status = String(
      req.query.status || "all"
    )
      .trim()
      .toLowerCase();

    const filterParts = [];

    // Search voice notes and student details.
    if (search) {
      const regex = new RegExp(
        escapeRegex(search),
        "i"
      );

      const matchingUsers = await User.find({
        $or: [
          { name: regex },
          { email: regex },
        ],
      })
        .select("firebaseUID")
        .lean();

      const matchingUids = matchingUsers
        .map((user) => String(user.firebaseUID || ""))
        .filter(Boolean);

      filterParts.push({
        $or: [
          { title: regex },
          { category: regex },
          { originalName: regex },
          { userId: regex },

          ...(matchingUids.length
            ? [{ userId: { $in: matchingUids } }]
            : []),
        ],
      });
    }

    // Filter by recording status.
    if (
      ["completed", "processing", "failed"].includes(status)
    ) {
      filterParts.push({ status });
    }

    const filter = filterParts.length
      ? { $and: filterParts }
      : {};

    const skip = (page - 1) * limit;

    const startOfWeek = startOfCurrentWeek();

    const thirtyDaysAgo = new Date(
      Date.now() - 30 * 24 * 60 * 60 * 1000
    );

    const [
      rows,
      filteredTotal,
      totalVoiceNotes,
      createdThisWeek,
      durationAgg,
      statusCounts,
      recentWriterIds,
      listeningAgg,
    ] = await Promise.all([
      // Voice note records.
      VoiceNote.find(filter)
        .select(
          [
            "userId",
            "title",
            "category",
            "originalName",
            "audioUrl",
            "mimeType",
            "fileSize",
            "duration",
            "transcript",
            "summary",
            "keyPoints",
            "status",
            "errorMessage",
            "isFavorite",
            "isPinned",
            "listeningSeconds",
            "createdAt",
            "updatedAt",
          ].join(" ")
        )
        .sort({ createdAt: -1, _id: -1 })
        .skip(skip)
        .limit(limit)
        .lean(),

      // Filtered total.
      VoiceNote.countDocuments(filter),

      // Total recordings.
      VoiceNote.countDocuments({}),

      // Recordings created this week.
      VoiceNote.countDocuments({
        createdAt: { $gte: startOfWeek },
      }),

      // Total recording duration.
      VoiceNote.aggregate([
        {
          $group: {
            _id: null,
            totalDurationSeconds: {
              $sum: {
                $max: [
                  { $ifNull: ["$duration", 0] },
                  0,
                ],
              },
            },
          },
        },
      ]),

      // Status statistics.
      VoiceNote.aggregate([
        {
          $group: {
            _id: "$status",
            count: { $sum: 1 },
          },
        },
      ]),

      // Active writers in last 30 days.
      VoiceNote.distinct("userId", {
        createdAt: { $gte: thirtyDaysAgo },
      }),

      // Total listening time.
      VoiceNote.aggregate([
        {
          $group: {
            _id: null,
            totalListeningSeconds: {
              $sum: {
                $max: [
                  { $ifNull: ["$listeningSeconds", 0] },
                  0,
                ],
              },
            },
          },
        },
      ]),
    ]);

    const usersByUid = await findUsersByVoiceNotes(rows);

    const recentUidList = [
      ...new Set(
        recentWriterIds
          .map(String)
          .filter(Boolean)
      ),
    ];

    const activeWriters = recentUidList.length
      ? await User.countDocuments({
          firebaseUID: { $in: recentUidList },
          role: { $ne: "admin" },
        })
      : 0;

    const totalPages = Math.max(
      1,
      Math.ceil(filteredTotal / limit)
    );

    const countByStatus = Object.fromEntries(
      statusCounts.map((item) => [
        String(item._id || "unknown").toLowerCase(),
        Number(item.count || 0),
      ])
    );

    res.set("Cache-Control", "no-store");

    return res.status(200).json({
      success: true,

      voiceNotes: rows.map((row) =>
        publicVoiceNote(row, usersByUid)
      ),

      stats: {
        totalVoiceNotes,

        totalDurationSeconds: Number(
          durationAgg[0]?.totalDurationSeconds || 0
        ),

        thisWeek: createdThisWeek,

        completed: Number(
          countByStatus.completed || 0
        ),

        processing: Number(
          countByStatus.processing || 0
        ),

        failed: Number(
          countByStatus.failed || 0
        ),

        activeWriters,

        totalListeningSeconds: Number(
          listeningAgg[0]?.totalListeningSeconds || 0
        ),
      },

      pagination: {
        page,
        limit,
        total: filteredTotal,
        pages: totalPages,
        hasPreviousPage: page > 1,
        hasNextPage: page < totalPages,
      },
    });
  } catch (error) {
    console.error(
      "[Admin Voice Notes] List request failed:",
      error
    );

    return res.status(500).json({
      success: false,
      message: "Failed to load voice notes from MongoDB.",
    });
  }
}

/**
 * GET /api/admin/voice-notes/:noteId
 *
 * Loads transcript and summary on demand.
 */
export async function getAdminVoiceNoteDetail(req, res) {
  try {
    // FIX: Supports both :noteId and :voiceNoteId.
    const voiceNoteId = getVoiceNoteId(req);

    if (!isValidVoiceNoteId(voiceNoteId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid voice-note ID.",
      });
    }

    const row = await VoiceNote.findById(voiceNoteId)
      .select(
        [
          "userId",
          "title",
          "category",
          "originalName",
          "audioUrl",
          "mimeType",
          "fileSize",
          "duration",
          "transcript",
          "summary",
          "keyPoints",
          "status",
          "errorMessage",
          "isFavorite",
          "isPinned",
          "listeningSeconds",
          "createdAt",
          "updatedAt",
        ].join(" ")
      )
      .lean();

    if (!row) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    const usersByUid = await findUsersByVoiceNotes([row]);

    return res.status(200).json({
      success: true,

      voiceNote: {
        ...publicVoiceNote(row, usersByUid),

        transcript: String(row.transcript || ""),
        summary: String(row.summary || ""),

        keyPoints: Array.isArray(row.keyPoints)
          ? row.keyPoints
          : [],

        errorMessage: String(row.errorMessage || ""),
      },
    });
  } catch (error) {
    console.error(
      "[Admin Voice Notes] Detail request failed:",
      error
    );

    return res.status(500).json({
      success: false,
      message: "Failed to load voice-note details.",
    });
  }
}

/**
 * DELETE /api/admin/voice-notes/:noteId
 *
 * Deletes MongoDB record and safely removes
 * the audio file from uploads/voice-notes.
 */
export async function deleteAdminVoiceNote(req, res) {
  try {
    // FIX: Supports both :noteId and :voiceNoteId.
    const voiceNoteId = getVoiceNoteId(req);

    if (!isValidVoiceNoteId(voiceNoteId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid voice-note ID.",
      });
    }

    const deleted = await VoiceNote.findByIdAndDelete(
      voiceNoteId
    )
      .select("_id title audioUrl")
      .lean();

    if (!deleted) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    let audioRemoved = false;

    const audioUrl = String(
      deleted.audioUrl || ""
    ).split("?")[0];

    const allowedPrefix = "/uploads/voice-notes/";

    if (audioUrl.startsWith(allowedPrefix)) {
      const filename = path.basename(audioUrl);

      const uploadDir = path.resolve(
        process.cwd(),
        "uploads",
        "voice-notes"
      );

      const filePath = path.resolve(
        uploadDir,
        filename
      );

      const isSafePath =
        filename.length > 0 &&
        filePath.startsWith(`${uploadDir}${path.sep}`);

      if (isSafePath) {
        try {
          await fs.unlink(filePath);
          audioRemoved = true;
        } catch (fileError) {
          if (fileError.code !== "ENOENT") {
            console.warn(
              "[Admin Voice Notes] Audio file cleanup failed:",
              fileError.message
            );
          }
        }
      }
    }

    return res.status(200).json({
      success: true,

      message: `Voice note "${
        deleted.title || "Untitled recording"
      }" deleted successfully.`,

      deletedId: String(deleted._id),

      audioRemoved,
    });
  } catch (error) {
    console.error(
      "[Admin Voice Notes] Delete request failed:",
      error
    );

    return res.status(500).json({
      success: false,
      message: "Failed to delete voice note.",
    });
  }
}
