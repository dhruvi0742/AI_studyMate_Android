
import Note from "../models/Note.js";
import { generateAINote } from "../services/noteAIService.js";

// ==========================================
// WORD COUNT HELPER
// ==========================================

const calculateWordCount = (text) => {
  if (!text || !text.trim()) return 0;

  return text.trim().split(/\s+/).filter(Boolean).length;
};

// ==========================================
// CREATE MANUAL NOTE
// ==========================================

export const createNote = async (req, res) => {
  try {
    const userId = req.user?.uid;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const {
      title,
      content,
      category,
      language,
      topic,
      tags,
    } = req.body;

    if (!title?.trim()) {
      return res.status(400).json({
        success: false,
        message: "Note title is required.",
      });
    }

    if (!content?.trim()) {
      return res.status(400).json({
        success: false,
        message: "Note content is required.",
      });
    }

    if (!category?.trim()) {
      return res.status(400).json({
        success: false,
        message: "Category is required.",
      });
    }

    const selectedLanguage = language || "English";

    const validLanguages = [
      "English",
      "Hindi",
      "Hinglish",
      "Gujarati",
    ];

    if (!validLanguages.includes(selectedLanguage)) {
      return res.status(400).json({
        success: false,
        message: "Invalid note language.",
      });
    }

    const note = await Note.create({
      userId,
      title: title.trim(),
      content: content.trim(),
      category: category.trim(),
      language: selectedLanguage,
      topic: topic?.trim() || title.trim(),
      tags: Array.isArray(tags)
        ? tags.filter(
            (tag) => typeof tag === "string" && tag.trim()
          ).map((tag) => tag.trim()).slice(0, 20)
        : [],
      isPinned: false,
      isFavorite: false,
      wordCount: calculateWordCount(content),
    });

    return res.status(201).json({
      success: true,
      message: "Note created successfully.",
      note,
    });
  } catch (error) {
    console.error("Create Note Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to create note.",
    });
  }
};

// ==========================================
// GENERATE AI NOTE
// ==========================================

export const generateNote = async (req, res) => {
  try {
    const userId = req.user?.uid;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const { category, language, topic } = req.body;

    if (!category?.trim() || !language?.trim() || !topic?.trim()) {
      return res.status(400).json({
        success: false,
        message: "Category, language and topic are required.",
      });
    }

    const validLanguages = [
      "English",
      "Hindi",
      "Hinglish",
      "Gujarati",
    ];

    if (!validLanguages.includes(language.trim())) {
      return res.status(400).json({
        success: false,
        message: "Invalid note language.",
      });
    }

    console.log("Generating AI Note...");
    console.log("User:", req.user.email || userId);
    console.log("Topic:", topic);

    const aiNote = await generateAINote({
      category: category.trim(),
      language: language.trim(),
      topic: topic.trim(),
    });

    const note = await Note.create({
      userId,
      title: aiNote.title,
      category: category.trim(),
      language: language.trim(),
      topic: topic.trim(),
      content: aiNote.content,
      tags: aiNote.tags || [],
      isPinned: false,
      isFavorite: false,
      wordCount: calculateWordCount(aiNote.content),
    });

    return res.status(201).json({
      success: true,
      message: "AI note generated successfully.",
      note,
    });
  } catch (error) {
    console.error("Generate Note Error:", error);

    return res.status(500).json({
      success: false,
      message: error.message || "Failed to generate note.",
    });
  }
};

// ==========================================
// GET ALL NOTES
// ==========================================

export const getNotes = async (req, res) => {
  try {
    const userId = req.user?.uid;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const notes = await Note.find({ userId })
      .sort({ isPinned: -1, updatedAt: -1 })
      .lean();

    return res.status(200).json({
      success: true,
      count: notes.length,
      notes,
    });
  } catch (error) {
    console.error("Get Notes Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to load notes.",
    });
  }
};

// ==========================================
// GET SINGLE NOTE
// ==========================================

export const getNote = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { noteId } = req.params;

    const note = await Note.findOne({
      _id: noteId,
      userId,
    });

    if (!note) {
      return res.status(404).json({
        success: false,
        message: "Note not found.",
      });
    }

    return res.status(200).json({
      success: true,
      note,
    });
  } catch (error) {
    console.error("Get Note Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to load note.",
    });
  }
};

// ==========================================
// UPDATE NOTE
// ==========================================

export const updateNote = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { noteId } = req.params;

    const {
      title,
      content,
      category,
      language,
      topic,
      tags,
    } = req.body;

    const note = await Note.findOne({
      _id: noteId,
      userId,
    });

    if (!note) {
      return res.status(404).json({
        success: false,
        message: "Note not found.",
      });
    }

    if (title !== undefined) {
      if (typeof title !== "string" || !title.trim()) {
        return res.status(400).json({
          success: false,
          message: "Note title cannot be empty.",
        });
      }
      note.title = title.trim();
    }

    if (content !== undefined) {
      if (typeof content !== "string" || !content.trim()) {
        return res.status(400).json({
          success: false,
          message: "Note content cannot be empty.",
        });
      }
      note.content = content.trim();
      note.wordCount = calculateWordCount(content);
    }

    if (category !== undefined) {
      if (typeof category !== "string" || !category.trim()) {
        return res.status(400).json({
          success: false,
          message: "Category cannot be empty.",
        });
      }
      note.category = category.trim();
    }

    if (language !== undefined) {
      const validLanguages = [
        "English",
        "Hindi",
        "Hinglish",
        "Gujarati",
      ];

      if (!validLanguages.includes(language)) {
        return res.status(400).json({
          success: false,
          message: "Invalid note language.",
        });
      }

      note.language = language;
    }

    if (topic !== undefined && typeof topic === "string") {
      note.topic = topic.trim();
    }

    if (tags !== undefined && Array.isArray(tags)) {
      note.tags = tags
        .filter((tag) => typeof tag === "string" && tag.trim())
        .map((tag) => tag.trim())
        .slice(0, 20);
    }

    await note.save();

    return res.status(200).json({
      success: true,
      message: "Note updated successfully.",
      note,
    });
  } catch (error) {
    console.error("Update Note Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to update note.",
    });
  }
};

// ==========================================
// TOGGLE PIN
// ==========================================

export const togglePin = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { noteId } = req.params;

    const note = await Note.findOne({
      _id: noteId,
      userId,
    });

    if (!note) {
      return res.status(404).json({
        success: false,
        message: "Note not found.",
      });
    }

    note.isPinned = !note.isPinned;
    await note.save();

    return res.status(200).json({
      success: true,
      message: note.isPinned ? "Note pinned." : "Note unpinned.",
      note,
    });
  } catch (error) {
    console.error("Toggle Pin Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to update pin.",
    });
  }
};

// ==========================================
// TOGGLE FAVORITE
// ==========================================

export const toggleFavorite = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { noteId } = req.params;

    const note = await Note.findOne({
      _id: noteId,
      userId,
    });

    if (!note) {
      return res.status(404).json({
        success: false,
        message: "Note not found.",
      });
    }

    note.isFavorite = !note.isFavorite;
    await note.save();

    return res.status(200).json({
      success: true,
      message: note.isFavorite
        ? "Note added to favorites."
        : "Note removed from favorites.",
      note,
    });
  } catch (error) {
    console.error("Toggle Favorite Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to update favorite.",
    });
  }
};

// ==========================================
// DELETE NOTE
// ==========================================

export const deleteNote = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { noteId } = req.params;

    const note = await Note.findOneAndDelete({
      _id: noteId,
      userId,
    });

    if (!note) {
      return res.status(404).json({
        success: false,
        message: "Note not found.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Note deleted successfully.",
    });
  } catch (error) {
    console.error("Delete Note Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to delete note.",
    });
  }
};

// ==========================================
// GET NOTE STATISTICS
// ==========================================

export const getNoteStats = async (req, res) => {
  try {
    const userId = req.user?.uid;

    const result = await Note.aggregate([
      {
        $match: { userId },
      },
      {
        $group: {
          _id: null,
          totalNotes: { $sum: 1 },
          pinned: {
            $sum: { $cond: ["$isPinned", 1, 0] },
          },
          favorites: {
            $sum: { $cond: ["$isFavorite", 1, 0] },
          },
          wordsWritten: { $sum: "$wordCount" },
        },
      },
    ]);

    const stats = result[0] || {
      totalNotes: 0,
      pinned: 0,
      favorites: 0,
      wordsWritten: 0,
    };

    return res.status(200).json({
      success: true,
      stats: {
        totalNotes: stats.totalNotes || 0,
        pinned: stats.pinned || 0,
        favorites: stats.favorites || 0,
        wordsWritten: stats.wordsWritten || 0,
      },
    });
  } catch (error) {
    console.error("Get Note Stats Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to load note statistics.",
    });
  }
};
