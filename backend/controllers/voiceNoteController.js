import fs from "fs";
import path from "path";
import VoiceNote from "../models/VoiceNote.js";

import {
  transcribeAudio,
  generateVoiceAnswer,
  generateVoiceSummary,
} from "../services/voiceAIService.js";

const uploadDirectory = path.resolve(
  process.cwd(),
  "uploads",
  "voice-notes"
);

const findOwnedVoiceNote = (voiceNoteId, userId) =>
  VoiceNote.findOne({ _id: voiceNoteId, userId });

// ============================================================
// GET ALL VOICE NOTES
// ============================================================

export const getVoiceNotes = async (req, res) => {
  try {
    const notes = await VoiceNote.find({ userId: req.user.uid })
      .sort({ isPinned: -1, createdAt: -1 })
      .lean();

    return res.status(200).json({
      success: true,
      voiceNotes: notes,
    });
  } catch (error) {
    console.error("Get Voice Notes Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to load voice notes.",
    });
  }
};

// ============================================================
// GET VOICE NOTE STATS
// ============================================================

export const getVoiceNoteStats = async (req, res) => {
  try {
    const notes = await VoiceNote.find({ userId: req.user.uid }).lean();

    const stats = {
      totalRecordings: notes.length,
      totalDuration: notes.reduce((sum, note) => sum + Number(note.duration || 0), 0),
      favorites: notes.filter((note) => note.isFavorite).length,
      listeningSeconds: notes.reduce(
        (sum, note) => sum + Number(note.listeningSeconds || 0),
        0
      ),
    };

    return res.status(200).json({ success: true, stats });
  } catch (error) {
    console.error("Voice Stats Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to load voice statistics.",
    });
  }
};

// ============================================================
// UPLOAD + TRANSCRIBE + AI ANSWER + SUMMARY
// ============================================================

export const uploadVoiceNote = async (req, res) => {
  let voiceNote = null;

  try {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: "Please provide an audio recording.",
      });
    }

    const title =
      typeof req.body.title === "string" && req.body.title.trim()
        ? req.body.title.trim().slice(0, 150)
        : "Voice Question";

    const category =
      typeof req.body.category === "string" && req.body.category.trim()
        ? req.body.category.trim()
        : "Other";

    const duration = Math.max(0, Number(req.body.duration || 0) || 0);

    voiceNote = await VoiceNote.create({
      userId: req.user.uid,
      title,
      category,
      originalName: req.file.originalname,
      audioUrl: `/api/voice-notes/${"PENDING"}/audio`,
      fileName: req.file.filename,
      mimeType: req.file.mimetype || "audio/webm",
      fileSize: req.file.size,
      duration,
      status: "processing",
    });

    // Store an authenticated API URL after MongoDB assigns the document ID.
    voiceNote.audioUrl = `/api/voice-notes/${voiceNote._id}/audio`;
    await voiceNote.save();

    console.log("Voice note created:", voiceNote._id);

    const transcript = await transcribeAudio(
      req.file.path,
      req.body.language || null
    );

    const [aiAnswer, aiSummary] = await Promise.all([
      generateVoiceAnswer(transcript),
      generateVoiceSummary(transcript),
    ]);

    const combinedKeyPoints = [
      ...(aiAnswer.keyPoints || []),
      ...(aiSummary.keyPoints || []),
    ]
      .map((item) => String(item).trim())
      .filter(Boolean)
      .filter((item, index, array) => array.indexOf(item) === index)
      .slice(0, 12);

    voiceNote.transcript = transcript;
    voiceNote.answer = aiAnswer.answer || "";
    voiceNote.summary = aiSummary.summary || "";
    voiceNote.keyPoints = combinedKeyPoints;
    voiceNote.status = "completed";
    voiceNote.errorMessage = "";
    await voiceNote.save();

    return res.status(201).json({
      success: true,
      message: "Voice note processed successfully.",
      voiceNote,
      transcript,
      answer: voiceNote.answer,
      summary: voiceNote.summary,
      keyPoints: voiceNote.keyPoints,
    });
  } catch (error) {
    console.error("Upload Voice Note Error:", error);

    if (voiceNote) {
      voiceNote.status = "failed";
      voiceNote.errorMessage = error.message || "Voice processing failed.";
      await voiceNote.save().catch((saveError) => {
        console.error("Could not save failed voice note status:", saveError);
      });
    }

    return res.status(500).json({
      success: false,
      message: error.message || "Failed to process voice note.",
      voiceNoteId: voiceNote?._id || null,
    });
  }
};

// ============================================================
// STREAM AUDIO - FIREBASE AUTH + USER OWNERSHIP REQUIRED
// ============================================================

export const streamVoiceNoteAudio = async (req, res) => {
  try {
    const voiceNote = await VoiceNote.findOne({
      _id: req.params.voiceNoteId,
      userId: req.user.uid,
    }).select("+fileName");

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    // Never trust a path supplied by the client or stored as an arbitrary path.
    const diskName = voiceNote.fileName || "";

    if (!diskName) {
      return res.status(404).json({
        success: false,
        message: "Audio file reference is unavailable for this recording.",
      });
    }

    const filePath = path.resolve(uploadDirectory, path.basename(diskName));

    if (!filePath.startsWith(`${uploadDirectory}${path.sep}`) || !fs.existsSync(filePath)) {
      return res.status(404).json({
        success: false,
        message: "Audio file not found on the server.",
      });
    }

    const stat = fs.statSync(filePath);
    res.setHeader("Content-Type", voiceNote.mimeType || "audio/webm");
    res.setHeader("Content-Length", stat.size);
    res.setHeader("Cache-Control", "private, no-store");
    res.setHeader("X-Content-Type-Options", "nosniff");

    const stream = fs.createReadStream(filePath);
    stream.on("error", (error) => {
      console.error("Audio stream error:", error);
      if (!res.headersSent) {
        res.status(500).end("Unable to read audio file.");
      } else {
        res.destroy(error);
      }
    });
    stream.pipe(res);
  } catch (error) {
    console.error("Stream Voice Note Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to play voice note.",
    });
  }
};

// ============================================================
// GET SINGLE VOICE NOTE
// ============================================================

export const getVoiceNote = async (req, res) => {
  try {
    const voiceNote = await findOwnedVoiceNote(
      req.params.voiceNoteId,
      req.user.uid
    );

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    return res.status(200).json({ success: true, voiceNote });
  } catch (error) {
    console.error("Get Voice Note Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to load voice note.",
    });
  }
};

// ============================================================
// RENAME
// ============================================================

export const renameVoiceNote = async (req, res) => {
  try {
    const title = typeof req.body.title === "string" ? req.body.title.trim() : "";

    if (!title) {
      return res.status(400).json({
        success: false,
        message: "Title is required.",
      });
    }

    if (title.length > 150) {
      return res.status(400).json({
        success: false,
        message: "Title cannot exceed 150 characters.",
      });
    }

    const voiceNote = await VoiceNote.findOneAndUpdate(
      { _id: req.params.voiceNoteId, userId: req.user.uid },
      { $set: { title } },
      { new: true, runValidators: true }
    );

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Voice note renamed successfully.",
      voiceNote,
    });
  } catch (error) {
    console.error("Rename Voice Note Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to rename voice note.",
    });
  }
};

// ============================================================
// FAVORITE
// ============================================================

export const toggleFavorite = async (req, res) => {
  try {
    const voiceNote = await findOwnedVoiceNote(
      req.params.voiceNoteId,
      req.user.uid
    );

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    voiceNote.isFavorite = !voiceNote.isFavorite;
    await voiceNote.save();

    return res.status(200).json({ success: true, voiceNote });
  } catch (error) {
    console.error("Toggle Favorite Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to update favorite.",
    });
  }
};

// ============================================================
// PIN
// ============================================================

export const togglePin = async (req, res) => {
  try {
    const voiceNote = await findOwnedVoiceNote(
      req.params.voiceNoteId,
      req.user.uid
    );

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    voiceNote.isPinned = !voiceNote.isPinned;
    await voiceNote.save();

    return res.status(200).json({ success: true, voiceNote });
  } catch (error) {
    console.error("Toggle Pin Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to update pin.",
    });
  }
};

// ============================================================
// LISTENING TIME
// ============================================================

export const updateListeningTime = async (req, res) => {
  try {
    const seconds = Math.max(0, Math.floor(Number(req.body.seconds || 0) || 0));

    const voiceNote = await VoiceNote.findOneAndUpdate(
      { _id: req.params.voiceNoteId, userId: req.user.uid },
      { $inc: { listeningSeconds: seconds } },
      { new: true }
    );

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    return res.status(200).json({ success: true, voiceNote });
  } catch (error) {
    console.error("Listening Time Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to update listening time.",
    });
  }
};

// ============================================================
// DELETE
// ============================================================

export const deleteVoiceNote = async (req, res) => {
  try {
    const voiceNote = await VoiceNote.findOne({
      _id: req.params.voiceNoteId,
      userId: req.user.uid,
    }).select("+fileName");

    if (!voiceNote) {
      return res.status(404).json({
        success: false,
        message: "Voice note not found.",
      });
    }

    // Delete only a basename from the dedicated voice-notes directory.
    const diskName = voiceNote.fileName || "";
    if (diskName) {
      const filePath = path.resolve(uploadDirectory, path.basename(diskName));

      if (filePath.startsWith(`${uploadDirectory}${path.sep}`) && fs.existsSync(filePath)) {
        await fs.promises.unlink(filePath);
      }
    }

    await VoiceNote.deleteOne({ _id: voiceNote._id, userId: req.user.uid });

    return res.status(200).json({
      success: true,
      message: "Voice note deleted successfully.",
    });
  } catch (error) {
    console.error("Delete Voice Note Error:", error);
    return res.status(500).json({
      success: false,
      message: "Failed to delete voice note.",
    });
  }
};
