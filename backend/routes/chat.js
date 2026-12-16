
import express from "express";
import Groq from "groq-sdk";

const router = express.Router();

router.post("/", async (req, res) => {
  try {
    const { messages } = req.body;

    if (!process.env.GROQ_API_KEY) {
      return res.status(500).json({
        success: false,
        message: "Groq API key is missing."
      });
    }

    if (!Array.isArray(messages) || messages.length === 0) {
      return res.status(400).json({
        success: false,
        message: "Please provide chat messages."
      });
    }

    const validMessages = messages.every(
      (message) =>
        ["user", "assistant"].includes(message.role) &&
        typeof message.content === "string" &&
        message.content.trim().length > 0
    );

    if (!validMessages) {
      return res.status(400).json({
        success: false,
        message: "Invalid message format."
      });
    }

    const groq = new Groq({
      apiKey: process.env.GROQ_API_KEY
    });

    const completion = await groq.chat.completions.create({
      messages: [
        {
          role: "system",
          content:
            "You are AI StudyMate, a friendly educational assistant. Explain concepts in simple English. Help students with programming, exams, notes, aptitude and learning. Use examples when useful."
        },
        ...messages.slice(-20)
      ],
      model: process.env.GROQ_MODEL || "llama-3.3-70b-versatile",
      temperature: 0.7,
      max_completion_tokens: 1024
    });

    const reply =
      completion.choices[0]?.message?.content || "No response generated.";

    return res.json({
      success: true,
      reply
    });
  } catch (error) {
    console.error("AI Chat Error:", error.message);

    return res.status(500).json({
      success: false,
      message: "Unable to generate AI response.",
      error: error.message
    });
  }
});

export default router;
