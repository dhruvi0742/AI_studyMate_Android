
import Groq from "groq-sdk";
import fs from "fs";

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY,
});

const cleanJsonText = (value = "") => {
  return value
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();
};

const parseJsonOrFallback = (content, fallback) => {
  const cleaned = cleanJsonText(content);

  try {
    return JSON.parse(cleaned);
  } catch (error) {
    console.error("JSON parsing failed:", error.message);
    return fallback(cleaned);
  }
};

// ==================================================
// AUDIO TRANSCRIPTION
// ==================================================

export const transcribeAudio = async (
  filePath,
  language = null
) => {
  try {
    if (!process.env.GROQ_API_KEY) {
      throw new Error("GROQ_API_KEY is missing.");
    }

    if (!fs.existsSync(filePath)) {
      throw new Error("Audio file not found.");
    }

    console.log("Starting audio transcription...");

    const request = {
      file: fs.createReadStream(filePath),
      model: "whisper-large-v3-turbo",
      response_format: "json",
      temperature: 0,
    };

    if (language && language !== "auto") {
      request.language = language;
    }

    const result =
      await groq.audio.transcriptions.create(request);

    const transcript = result?.text?.trim() || "";

    if (!transcript) {
      throw new Error("No speech detected.");
    }

    console.log("Transcription completed.");

    return transcript;

  } catch (error) {
    console.error(
      "Transcription Error:",
      error.message
    );

    throw new Error(error.message);
  }
};

// ==================================================
// GENERATE AI ANSWER
// ==================================================

export const generateVoiceAnswer = async (transcript) => {
  try {
    if (!transcript?.trim()) {
      throw new Error("Transcript is empty.");
    }

    const prompt = `
You are AI StudyMate, an intelligent study
assistant for MCA students.

Student message:
"""
${transcript.slice(0, 20000)}
"""

Instructions:
- Answer questions clearly.
- Explain study topics in simple language.
- Provide examples where useful.
- For coding questions, provide correct code.
- Do not invent facts.
- Keep answers student-friendly.

Return only valid JSON:

{
  "answer": "Complete answer",
  "keyPoints": [
    "Important point 1",
    "Important point 2"
  ]
}
`;

    const response =
      await groq.chat.completions.create({
        model: "openai/gpt-oss-120b",
        messages: [
          {
            role: "system",
            content:
              "You are AI StudyMate. Return valid JSON only.",
          },
          {
            role: "user",
            content: prompt,
          },
        ],
        temperature: 0.3,
        max_completion_tokens: 2000,
      });

    const content =
      response?.choices?.[0]?.message?.content || "";

    const result = parseJsonOrFallback(
      content,
      (raw) => ({
        answer: raw,
        keyPoints: [],
      })
    );

    return {
      answer: String(
        result.answer || "Unable to generate answer."
      ),
      keyPoints: Array.isArray(result.keyPoints)
        ? result.keyPoints.map(String)
        : [],
    };

  } catch (error) {
    console.error(
      "Voice Answer Error:",
      error.message
    );

    throw new Error(error.message);
  }
};

// ==================================================
// GENERATE VOICE SUMMARY
// ==================================================

export const generateVoiceSummary = async (transcript) => {
  try {
    if (!transcript?.trim()) {
      throw new Error("Transcript is empty.");
    }

    const prompt = `
You are an AI study assistant for MCA students.

Summarize the following voice transcript:

"""
${transcript.slice(0, 50000)}
"""

Generate:
1. Short and clear summary.
2. Important key points.
3. Simple student-friendly language.

Do not invent information.

Return only valid JSON:

{
  "summary": "Short summary",
  "keyPoints": [
    "Important point 1",
    "Important point 2"
  ]
}
`;

    const response =
      await groq.chat.completions.create({
        model: "openai/gpt-oss-120b",
        messages: [
          {
            role: "system",
            content:
              "You are a helpful study assistant. Return valid JSON only.",
          },
          {
            role: "user",
            content: prompt,
          },
        ],
        temperature: 0.3,
        max_completion_tokens: 1500,
      });

    const content =
      response?.choices?.[0]?.message?.content || "";

    const result = parseJsonOrFallback(
      content,
      (raw) => ({
        summary: raw,
        keyPoints: [],
      })
    );

    return {
      summary: String(result.summary || ""),
      keyPoints: Array.isArray(result.keyPoints)
        ? result.keyPoints.map(String)
        : [],
    };

  } catch (error) {
    console.error(
      "Voice Summary Error:",
      error.message
    );

    throw new Error(error.message);
  }
};
