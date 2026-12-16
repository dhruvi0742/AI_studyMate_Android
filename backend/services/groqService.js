
import Groq from "groq-sdk";

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY,
  maxRetries: 0,
});

const wait = (ms) =>
  new Promise((resolve) => setTimeout(resolve, ms));

const getRetryDelay = (error, attempt) => {
  const headers = error?.headers;

  const retryAfterMs =
    headers?.get?.("retry-after-ms");

  if (retryAfterMs) {
    const milliseconds = Number(retryAfterMs);

    if (Number.isFinite(milliseconds) && milliseconds > 0) {
      return Math.ceil(milliseconds) + 1000;
    }
  }

  const retryAfter = headers?.get?.("retry-after");

  if (retryAfter) {
    const seconds = Number(retryAfter);

    if (Number.isFinite(seconds) && seconds > 0) {
      return Math.ceil(seconds * 1000) + 1000;
    }

    const retryDate = Date.parse(retryAfter);

    if (!Number.isNaN(retryDate)) {
      return Math.max(1000, retryDate - Date.now() + 1000);
    }
  }

  const errorMessage = error?.message || "";

  const match = errorMessage.match(
    /try again in\s+([\d.]+)\s*(ms|s|seconds?)/i
  );

  if (match) {
    const value = Number(match[1]);
    const unit = match[2].toLowerCase();

    if (Number.isFinite(value) && value > 0) {
      const milliseconds =
        unit === "ms" ? value : value * 1000;

      return Math.ceil(milliseconds) + 1000;
    }
  }

  return [5000, 10000, 15000][attempt] || 15000;
};

// ==========================================
// GENERATE AI RESPONSE
// ==========================================

export const generateAIResponse = async (messages) => {
  if (!process.env.GROQ_API_KEY) {
    throw new Error("GROQ_API_KEY is missing in .env file.");
  }

  if (!Array.isArray(messages) || messages.length === 0) {
    throw new Error("Messages are required.");
  }

  const normalizedMessages = messages.map((message) => {
    if (
      !message ||
      !["system", "user", "assistant"].includes(message.role)
    ) {
      throw new Error("Invalid message role.");
    }

    if (
      message.content === undefined ||
      message.content === null
    ) {
      throw new Error("Message content is required.");
    }

    return {
      role: message.role,
      content: String(message.content),
    };
  });

  // Determine format from latest user message only
  const latestUserMessage = [...normalizedMessages]
    .reverse()
    .find((message) => message.role === "user");

  const asksForJSON =
    /valid\s+json|json\s+format|only\s+json|return\s+json/i.test(
      latestUserMessage?.content || ""
    );

  const systemMessage = asksForJSON
    ? {
        role: "system",
        content: `
You are AI StudyMate, an academic study assistant.

Return exactly one valid JSON object.
Do not use Markdown code fences.
Do not write explanations outside JSON.
Use double quotes for keys and string values.
Escape special characters correctly.
Do not use trailing commas.
Follow the requested JSON structure.
Do not invent information.
Keep the response concise but complete.
        `.trim(),
      }
    : {
        role: "system",
        content: `
You are AI StudyMate, an intelligent AI study assistant.

Your purpose is to help students learn and prepare for exams.

Rules:
1. Explain difficult concepts in simple English.
2. Use simple examples wherever helpful.
3. Give step-by-step explanations for programming questions.
4. Use headings and numbered lists when useful.
5. Provide correct code with explanations.
6. For exam questions, provide clear and structured answers.
7. Avoid unnecessary lengthy explanations.
8. If a question is unclear, ask for clarification.
        `.trim(),
      };

  const maxTokens = asksForJSON ? 1500 : 1200;

  const requestMessages = [
    systemMessage,
    ...normalizedMessages.filter(
      (message) => message.role !== "system"
    ),
  ];

  // One initial request + maximum two retries
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const completion =
        await groq.chat.completions.create({
          model: "openai/gpt-oss-120b",
          messages: requestMessages,
          temperature: asksForJSON ? 0.2 : 0.7,
          max_completion_tokens: maxTokens,
        });

      const choice = completion?.choices?.[0];
      const answer = choice?.message?.content;
      const finishReason = choice?.finish_reason;

      console.log("Groq response received successfully.");
      console.log("Finish Reason:", finishReason);

      if (finishReason === "length") {
        throw new Error(
          "AI response reached the output token limit. Please ask a shorter question."
        );
      }

      if (
        typeof answer !== "string" ||
        !answer.trim()
      ) {
        throw new Error("No response received from Groq.");
      }

      return answer.trim();
    } catch (error) {
      const status =
        error?.status || error?.statusCode;

      const isRateLimit = status === 429;
      const isServerError =
        status >= 500 && status <= 599;

      console.error(
        "Groq AI Error:",
        error?.message || error
      );

      if (
        attempt < 2 &&
        (isRateLimit || isServerError)
      ) {
        const delay = getRetryDelay(error, attempt);

        console.log(
          `Retry ${attempt + 1}/2 after ${Math.ceil(
            delay / 1000
          )} seconds.`
        );

        await wait(delay);
        continue;
      }

      throw new Error(
        error?.message || "Failed to generate AI response."
      );
    }
  }

  throw new Error("Groq request failed.");
};

// ==========================================
// TEST GROQ
// ==========================================

export const testGroq = async () => {
  return generateAIResponse([
    {
      role: "user",
      content: "Explain React in one simple paragraph.",
    },
  ]);
};
