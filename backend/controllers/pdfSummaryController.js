
import mongoose from "mongoose";

import PdfSummary from "../models/PdfSummary.js";
import { extractPdfText } from "../services/pdfService.js";
import { generateAIResponse } from "../services/groqService.js";

// ==========================================
// CONFIGURATION
// ==========================================

const CHUNK_SIZE = 1500;
const MIN_CHUNK_SIZE = 500;

// ==========================================
// PARSE AI JSON RESPONSE
// ==========================================

const parseAIResponse = (response) => {
  let cleaned = String(response || "").trim();

  cleaned = cleaned
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();

  const start = cleaned.indexOf("{");
  const end = cleaned.lastIndexOf("}");

  if (start === -1 || end <= start) {
    throw new Error("AI returned invalid JSON.");
  }

  const parsed = JSON.parse(
    cleaned.substring(start, end + 1)
  );

  return {
    summary:
      typeof parsed.summary === "string"
        ? parsed.summary
        : "",

    importantPoints: Array.isArray(parsed.importantPoints)
      ? parsed.importantPoints.filter(
          (item) => typeof item === "string"
        )
      : [],

    keyTopics: Array.isArray(parsed.keyTopics)
      ? parsed.keyTopics.filter(
          (item) => typeof item === "string"
        )
      : [],
  };
};

// ==========================================
// SPLIT TEXT INTO SMALLER CHUNKS
// ==========================================

const splitTextIntoChunks = (
  text,
  chunkSize = CHUNK_SIZE
) => {
  const chunks = [];
  let start = 0;

  while (start < text.length) {
    let end = Math.min(start + chunkSize, text.length);

    if (end < text.length) {
      const paragraphBreak = text.lastIndexOf("\n\n", end);

      if (paragraphBreak > start + chunkSize * 0.4) {
        end = paragraphBreak;
      } else {
        const sentenceBreak = text.lastIndexOf(". ", end);

        if (sentenceBreak > start + chunkSize * 0.4) {
          end = sentenceBreak + 1;
        }
      }
    }

    // Prevent an infinite loop if no useful boundary is found.
    if (end <= start) {
      end = Math.min(start + chunkSize, text.length);
    }

    const chunk = text.substring(start, end).trim();

    if (chunk) {
      chunks.push(chunk);
    }

    start = end;
  }

  return chunks;
};

// ==========================================
// SPLIT A FAILED CHUNK INTO SMALLER PARTS
// ==========================================

const splitFailedChunk = (text) => {
  const targetSize = Math.floor(text.length / 2);

  let chunks = splitTextIntoChunks(
    text,
    Math.max(MIN_CHUNK_SIZE, targetSize)
  );

  // Fallback: split exactly in half if boundaries
  // did not produce multiple chunks.
  if (chunks.length <= 1) {
    const middle = Math.floor(text.length / 2);

    chunks = [
      text.substring(0, middle).trim(),
      text.substring(middle).trim(),
    ].filter(Boolean);
  }

  return chunks;
};

// ==========================================
// CHECK IF RESPONSE WAS TRUNCATED
// ==========================================

const isTruncationError = (error) => {
  const message = error?.message || "";

  return (
    /truncated/i.test(message) ||
    /output token limit/i.test(message) ||
    /finish_reason.*length/i.test(message)
  );
};

// ==========================================
// DETECT CHAPTER HEADINGS
// ==========================================

const detectChapterHeading = (line) => {
  const value = line.trim();

  if (!value || value.length > 150) {
    return false;
  }

  const patterns = [
    /^(chapter|chap)\s+([0-9ivxlcdm]+|one|two|three|four|five|six|seven|eight|nine|ten)\b/i,
    /^(unit|module|lesson|part)\s+([0-9ivxlcdm]+|one|two|three|four|five|six|seven|eight|nine|ten)\b/i,
    /^(अध्याय|इकाई)\s*([0-9०-९]+)?/i,
  ];

  return patterns.some((pattern) => pattern.test(value));
};

// ==========================================
// SPLIT PDF INTO CHAPTERS
// ==========================================

const splitPdfIntoChapters = (text) => {
  const lines = text.split(/\r?\n/);

  const chapters = [];
  let current = null;
  let preliminary = [];

  for (const line of lines) {
    if (detectChapterHeading(line)) {
      if (current) {
        chapters.push(current);
      } else if (preliminary.join("\n").trim()) {
        chapters.push({
          title: "Introduction and Preliminary Content",
          content: preliminary.join("\n").trim(),
        });
      }

      current = {
        title: line.trim(),
        content: line + "\n",
      };
    } else if (current) {
      current.content += line + "\n";
    } else {
      preliminary.push(line);
    }
  }

  if (current) {
    chapters.push(current);
  } else if (preliminary.join("\n").trim()) {
    chapters.push({
      title: "PDF Content",
      content: preliminary.join("\n").trim(),
    });
  }

  // If no chapter headings were detected,
  // divide the entire PDF into smaller sections.
  if (chapters.length === 1) {
    const content = chapters[0].content;
    const chunks = splitTextIntoChunks(content);

    if (chunks.length > 1) {
      return chunks.map((chunk, index) => ({
        title: `Section ${index + 1}`,
        content: chunk,
      }));
    }
  }

  return chapters;
};

// ==========================================
// GENERATE ONE CHUNK SUMMARY
// ==========================================

const generateChunkSummary = async (
  chapterTitle,
  chunk,
  chunkNumber,
  totalChunks
) => {
  const prompt = `
You are an academic study notes assistant.

Create concise, accurate, student-friendly study notes
from the supplied PDF content.

Chapter: ${chapterTitle}
Part: ${chunkNumber} of ${totalChunks}

Return ONLY valid JSON in this exact format:

{
  "summary": "Short but useful study notes in Markdown",
  "importantPoints": ["Point 1", "Point 2"],
  "keyTopics": ["Topic 1", "Topic 2"]
}

STRICT RULES:

1. Return one complete valid JSON object.
2. Do not use Markdown code fences.
3. Keep summary approximately 100-150 words.
4. Include maximum 5 important points.
5. Include maximum 5 key topics.
6. Explain concepts in simple student-friendly English.
7. Preserve important definitions and technical terms.
8. Include formulas or examples only when present in the content.
9. Do not repeat information unnecessarily.
10. Do not invent information.
11. Do not include information absent from the supplied content.
12. Keep JSON short, valid and complete.
13. Use double quotes for JSON keys and string values.

PDF CONTENT:

${chunk}
`;

  const response = await generateAIResponse([
    {
      role: "user",
      content: prompt,
    },
  ]);

  const result = parseAIResponse(response);

  if (!result.summary.trim()) {
    throw new Error(
      `Empty AI summary for ${chapterTitle}, part ${chunkNumber}.`
    );
  }

  return result;
};

// ==========================================
// BUILD COMPLETE SUMMARY LOCALLY
// No extra Groq request required
// ==========================================

const buildCompleteSummary = (topics) => {
  return topics
    .map((topic) => {
      const points = topic.importantPoints?.length
        ? `\n\n**Important Points:**\n${topic.importantPoints
            .map((point, index) => `${index + 1}. ${point}`)
            .join("\n")}`
        : "";

      return `## ${topic.topicTitle}\n\n${topic.summary}${points}`;
    })
    .join("\n\n---\n\n");
};

// ==========================================
// REMOVE DUPLICATE POINTS
// ==========================================

const uniqueStrings = (items) => {
  return [
    ...new Set(
      items
        .filter((item) => typeof item === "string")
        .map((item) => item.trim())
        .filter(Boolean)
    ),
  ];
};

// ==========================================
// SAVE ONE COMPLETED SUMMARY TO MONGODB
// ==========================================

const saveCompletedTopic = async (
  pdfRecord,
  result,
  topicTitle,
  topicNumber
) => {
  pdfRecord.topicSummaries.push({
    topicNumber,
    topicTitle,
    summary: result.summary,
    importantPoints: result.importantPoints,
    keyTopics: result.keyTopics,
  });

  pdfRecord.summary = buildCompleteSummary(
    pdfRecord.topicSummaries
  );

  pdfRecord.importantPoints = uniqueStrings(
    pdfRecord.topicSummaries.flatMap(
      (topic) => topic.importantPoints || []
    )
  );

  pdfRecord.keyTopics = uniqueStrings(
    pdfRecord.topicSummaries.flatMap(
      (topic) => topic.keyTopics || []
    )
  );

  pdfRecord.status = "processing";
  pdfRecord.errorMessage = "";

  await pdfRecord.save();

  console.log(
    `Saved ${pdfRecord.topicSummaries.length} section(s) to MongoDB.`
  );
};

// ==========================================
// UPLOAD AND SUMMARIZE PDF
// POST /api/pdf/upload
// ==========================================

export const uploadAndSummarizePdf = async (req, res) => {
  let pdfRecord = null;
  let topicNumber = 0;

  try {
    const userId = req.user?.uid;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required. Please login.",
      });
    }

    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: "Please upload a PDF file.",
      });
    }

    const allowedMimeTypes = [
      "application/pdf",
      "application/octet-stream",
      "application/x-pdf",
    ];

    if (!allowedMimeTypes.includes(req.file.mimetype)) {
      return res.status(400).json({
        success: false,
        message: "Only PDF files are allowed.",
      });
    }

    if (
      !req.file.originalname
        .toLowerCase()
        .endsWith(".pdf")
    ) {
      return res.status(400).json({
        success: false,
        message: "Please select a valid PDF file.",
      });
    }

    const buffer = req.file.buffer;

    if (!buffer || buffer.length < 5) {
      return res.status(400).json({
        success: false,
        message: "PDF file is empty or invalid.",
      });
    }

    const signature = buffer
      .subarray(0, 5)
      .toString("ascii");

    if (signature !== "%PDF-") {
      return res.status(400).json({
        success: false,
        message: "The selected file is not a valid PDF.",
      });
    }

    console.log("==================================");
    console.log("PDF PROCESSING STARTED");
    console.log("File:", req.file.originalname);
    console.log("User:", userId);
    console.log("Size:", req.file.size);

    // Create processing record first.
    pdfRecord = await PdfSummary.create({
      userId,
      originalName: req.file.originalname,
      fileSize: req.file.size,
      status: "processing",
      summary: "",
      importantPoints: [],
      keyTopics: [],
      topicSummaries: [],
      errorMessage: "",
    });

    // Extract PDF text.
    console.log("Starting PDF text extraction...");

    const extracted = await extractPdfText(buffer);

    const pdfText = extracted?.text || "";
    const pages = extracted?.pages || 0;

    console.log("Pages:", pages);
    console.log("Characters:", pdfText.length);

    if (!pdfText.trim() || pdfText.trim().length < 30) {
      throw new Error(
        "PDF contains too little readable text. It may be scanned or image-based."
      );
    }

    pdfRecord.pages = pages;
    await pdfRecord.save();

    // Detect chapters.
    const chapters = splitPdfIntoChapters(pdfText);

    if (!chapters.length) {
      throw new Error("No readable PDF sections found.");
    }

    console.log("Detected chapters/sections:", chapters.length);

    // ======================================
    // PROCESS CHUNK WITH AUTOMATIC RECOVERY
    // ======================================

    const processChunk = async (
      chapterTitle,
      chunk,
      partLabel,
      isOriginalSingleChunk
    ) => {
      try {
        console.log(
          `${chapterTitle}: processing part ${partLabel}, ${chunk.length} characters`
        );

        const result = await generateChunkSummary(
          chapterTitle,
          chunk,
          partLabel,
          "adaptive"
        );

        topicNumber++;

        const topicTitle = isOriginalSingleChunk
          ? chapterTitle
          : `${chapterTitle} - Part ${partLabel}`;

        await saveCompletedTopic(
          pdfRecord,
          result,
          topicTitle,
          topicNumber
        );

      } catch (error) {
        // Only automatically split when the AI response
        // was truncated due to the output token limit.
        if (isTruncationError(error)) {
          if (chunk.length <= MIN_CHUNK_SIZE) {
            throw new Error(
              `AI response is still too long for ${chapterTitle}, part ${partLabel}. Minimum chunk size reached.`
            );
          }

          console.log(
            `Response truncated for ${chapterTitle}, part ${partLabel}.`
          );

          console.log("Splitting failed chunk into smaller parts...");

          const smallerChunks = splitFailedChunk(chunk);

          if (smallerChunks.length <= 1) {
            throw error;
          }

          for (
            let index = 0;
            index < smallerChunks.length;
            index++
          ) {
            const nextLabel = `${partLabel}.${index + 1}`;

            await processChunk(
              chapterTitle,
              smallerChunks[index],
              nextLabel,
              false
            );
          }

          return;
        }

        // Other errors are not silently retried by splitting.
        throw error;
      }
    };

    // ======================================
    // PROCESS CHAPTERS SEQUENTIALLY
    // ======================================

    for (
      let chapterIndex = 0;
      chapterIndex < chapters.length;
      chapterIndex++
    ) {
      const chapter = chapters[chapterIndex];

      console.log(`Processing ${chapter.title}...`);

      const chunks = splitTextIntoChunks(
        chapter.content,
        CHUNK_SIZE
      );

      if (!chunks.length) {
        continue;
      }

      for (
        let chunkIndex = 0;
        chunkIndex < chunks.length;
        chunkIndex++
      ) {
        await processChunk(
          chapter.title,
          chunks[chunkIndex],
          `${chunkIndex + 1}`,
          chunks.length === 1
        );
      }
    }

    // ======================================
    // FINALIZE PDF
    // ======================================

    if (!pdfRecord.topicSummaries.length) {
      throw new Error("No summaries were generated.");
    }

    // Complete without another AI merge request.
    pdfRecord.summary = buildCompleteSummary(
      pdfRecord.topicSummaries
    );

    pdfRecord.importantPoints = uniqueStrings(
      pdfRecord.topicSummaries.flatMap(
        (topic) => topic.importantPoints || []
      )
    );

    pdfRecord.keyTopics = uniqueStrings(
      pdfRecord.topicSummaries.flatMap(
        (topic) => topic.keyTopics || []
      )
    );

    pdfRecord.status = "completed";
    pdfRecord.errorMessage = "";

    await pdfRecord.save();

    console.log("PDF PROCESSING COMPLETED");
    console.log("Saved topics:", pdfRecord.topicSummaries.length);
    console.log("==================================");

    return res.status(201).json({
      success: true,
      message: "PDF summary generated and saved successfully.",

      pdf: {
        id: pdfRecord._id.toString(),
        originalName: pdfRecord.originalName,
        fileSize: pdfRecord.fileSize,
        pages: pdfRecord.pages,
        status: pdfRecord.status,

        summary: pdfRecord.summary,
        importantPoints: pdfRecord.importantPoints,
        keyTopics: pdfRecord.keyTopics,

        chapterSummaries: pdfRecord.topicSummaries,
        topicSummaries: pdfRecord.topicSummaries,

        createdAt: pdfRecord.createdAt,
        updatedAt: pdfRecord.updatedAt,
      },
    });

  } catch (error) {
    console.error("PDF Summary Error:", error?.message || error);

    if (pdfRecord) {
      try {
        // Preserve every successfully saved topic.
        pdfRecord.summary = buildCompleteSummary(
          pdfRecord.topicSummaries || []
        );

        pdfRecord.importantPoints = uniqueStrings(
          (pdfRecord.topicSummaries || []).flatMap(
            (topic) => topic.importantPoints || []
          )
        );

        pdfRecord.keyTopics = uniqueStrings(
          (pdfRecord.topicSummaries || []).flatMap(
            (topic) => topic.keyTopics || []
          )
        );

        pdfRecord.status = "failed";
        pdfRecord.errorMessage =
          error?.message || "PDF processing failed.";

        await pdfRecord.save();

      } catch (saveError) {
        console.error(
          "Failed to save PDF error:",
          saveError.message
        );
      }
    }

    return res.status(500).json({
      success: false,
      message: error?.message || "Failed to summarize PDF.",

      pdfId: pdfRecord?._id?.toString() || null,

      savedTopics:
        pdfRecord?.topicSummaries?.length || 0,
    });
  }
};

// ==========================================
// GET USER PDF HISTORY
// GET /api/pdf
// ==========================================

export const getPdfSummaries = async (req, res) => {
  try {
    const userId = req.user?.uid;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const pdfs = await PdfSummary.find({ userId })
      .sort({ createdAt: -1 })
      .lean();

    return res.status(200).json({
      success: true,
      count: pdfs.length,

      pdfs: pdfs.map((pdf) => ({
        ...pdf,
        chapterSummaries: pdf.topicSummaries || [],
      })),
    });

  } catch (error) {
    console.error("Get PDF History Error:", error.message);

    return res.status(500).json({
      success: false,
      message: "Failed to load PDF history.",
    });
  }
};

// ==========================================
// GET PDF STATISTICS
// GET /api/pdf/stats
// ==========================================

export const getPdfStats = async (req, res) => {
  try {
    const userId = req.user?.uid;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const totalPdfs = await PdfSummary.countDocuments({ userId });

    const summarized = await PdfSummary.countDocuments({
      userId,
      status: "completed",
    });

    const processing = await PdfSummary.countDocuments({
      userId,
      status: "processing",
    });

    const failed = await PdfSummary.countDocuments({
      userId,
      status: "failed",
    });

    const result = await PdfSummary.aggregate([
      {
        $match: {
          userId,
          status: "completed",
        },
      },
      {
        $group: {
          _id: null,
          totalPages: {
            $sum: "$pages",
          },
        },
      },
    ]);

    const pagesStudied =
      result.length > 0 ? result[0].totalPages : 0;

    return res.status(200).json({
      success: true,

      stats: {
        totalPdfs,
        summarized,
        processing,
        failed,
        pagesStudied,
      },
    });

  } catch (error) {
    console.error("Get PDF Stats Error:", error.message);

    return res.status(500).json({
      success: false,
      message: "Failed to load PDF statistics.",
    });
  }
};

// ==========================================
// GET SINGLE PDF SUMMARY
// GET /api/pdf/:pdfId
// ==========================================

export const getPdfSummary = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { pdfId } = req.params;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    if (!mongoose.Types.ObjectId.isValid(pdfId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid PDF ID.",
      });
    }

    const pdf = await PdfSummary.findOne({
      _id: pdfId,
      userId,
    }).lean();

    if (!pdf) {
      return res.status(404).json({
        success: false,
        message: "PDF not found.",
      });
    }

    return res.status(200).json({
      success: true,

      pdf: {
        ...pdf,
        chapterSummaries: pdf.topicSummaries || [],
      },
    });

  } catch (error) {
    console.error("Get PDF Error:", error.message);

    return res.status(500).json({
      success: false,
      message: "Failed to load PDF summary.",
    });
  }
};

// ==========================================
// DELETE PDF SUMMARY
// DELETE /api/pdf/:pdfId
// ==========================================

export const deletePdfSummary = async (req, res) => {
  try {
    const userId = req.user?.uid;
    const { pdfId } = req.params;

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    if (!mongoose.Types.ObjectId.isValid(pdfId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid PDF ID.",
      });
    }

    const deleted = await PdfSummary.findOneAndDelete({
      _id: pdfId,
      userId,
    });

    if (!deleted) {
      return res.status(404).json({
        success: false,
        message: "PDF not found.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "PDF deleted successfully.",
    });

  } catch (error) {
    console.error("Delete PDF Error:", error.message);

    return res.status(500).json({
      success: false,
      message: "Failed to delete PDF.",
    });
  }
};
