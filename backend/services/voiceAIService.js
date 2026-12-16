import Groq from "groq-sdk";
import fs from "fs";

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY,
});

const cleanJsonText = (value = "") =>
  value
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();

const parseJsonOrFallback = (content, fallback) => {
  const cleaned = cleanJsonText(content);

  try {
    return JSON.parse(cleaned);
  } catch {
    return fallback(cleaned);
  }
};

// ============================================================
// TRANSCRIBE AUDIO
// ============================================================

export const transcribeAudio = async (filePath, language = null) => {
  try {
    if (!process.env.GROQ_API_KEY) {
      throw new Error("GROQ_API_KEY is not configured in backend .env.");
    }

    if (!fs.existsSync(filePath)) {
      throw new Error("Uploaded audio file could not be found.");
    }

    console.log("Starting audio transcription...");

    const request = {
      file: fs.createReadStream(filePath),
      model: "whisper-large-v3-turbo",
      response_format: "json",
      temperature: 0,
    };

    // Leave language empty to let Whisper detect the spoken language.
    if (language && language !== "auto") {
      request.language = language;
    }

    const transcription = await groq.audio.transcriptions.create(request);
    const transcript = transcription?.text?.trim() || "";

    if (!transcript) {
      throw new Error("No speech could be detected in the recording.");
    }

    console.log("Audio transcription completed. Length:", transcript.length);
    return transcript;
  } catch (error) {
    console.error("Audio Transcription Error:", error.message);
    throw new Error(error.message || "Failed to transcribe audio.");
  }
};

// ============================================================
// GENERATE AI ANSWER
// ============================================================

export const generateVoiceAnswer = async (transcript) => {
  try {
    if (!transcript?.trim()) {
      throw new Error("Transcript is empty.");
    }

    const prompt = `
You are AI StudyMate, an intelligent study assistant for MCA students.

The student spoke this message:
"""
${transcript.slice(0, 20000)}
"""

Understand what the student is asking or explaining.
- If it is a question, answer clearly in simple student-friendly language.
- If it is a study topic, explain the definition, important points and a useful example.
- If it is a coding question, provide correct code when useful and explain it simply.
- Do not invent facts.
- Keep the answer useful and reasonably concise.

Return only valid JSON:
{
  "answer": "complete answer",
  "keyPoints": ["important point 1", "important point 2"]
}
`;

    const response = await groq.chat.completions.create({
      model: "openai/gpt-oss-120b",
      messages: [
        {
          role: "system",
          content: "You are AI StudyMate, a helpful MCA study assistant. Return valid JSON only.",
        },
        { role: "user", content: prompt },
      ],
      temperature: 0.3,
      max_completion_tokens: 2000,
    });

    const content = response?.choices?.[0]?.message?.content || "";
    const result = parseJsonOrFallback(content, (raw) => ({
      answer: raw,
      keyPoints: [],
    }));

    return {
      answer: String(result?.answer || content || "I could not generate an answer."),
      keyPoints: Array.isArray(result?.keyPoints)
        ? result.keyPoints.map(String)
        : [],
    };
  } catch (error) {
    console.error("Voice AI Answer Error:", error.message);
    throw new Error(error.message || "Failed to generate AI answer.");
  }
};

// ============================================================
// GENERATE SUMMARY
// ============================================================

export const generateVoiceSummary = async (transcript) => {
  try {
    if (!transcript?.trim()) {
      throw new Error("Transcript is empty.");
    }

    const prompt = `
You are an AI study assistant for MCA students.

Summarize this voice-note transcript:
"""
${transcript.slice(0, 50000)}
"""

Create:
1. A short, clear summary in simple student-friendly language.
2. Important key points.

Do not invent information.

Return only valid JSON:
{
  "summary": "short clear summary",
  "keyPoints": ["important point 1", "important point 2"]
}
`;

    const response = await groq.chat.completions.create({
      model: "openai/gpt-oss-120b",
      messages: [
        {
          role: "system",
          content: "You are a helpful AI study assistant. Return valid JSON only.",
        },
        { role: "user", content: prompt },
      ],
      temperature: 0.3,
      max_completion_tokens: 1500,
    });

    const content = response?.choices?.[0]?.message?.content || "";
    const result = parseJsonOrFallback(content, (raw) => ({
      summary: raw,
      keyPoints: [],
    }));

    return {
      summary: String(result?.summary || ""),
      keyPoints: Array.isArray(result?.keyPoints)
        ? result.keyPoints.map(String)
        : [],
    };
  } catch (error) {
    console.error("Voice Summary Error:", error.message);
    throw new Error(error.message || "Failed to generate voice summary.");
  }
};
