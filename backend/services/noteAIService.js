
import Groq from "groq-sdk";

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY,
});

export const generateAINote = async ({
  category,
  language,
  topic,
}) => {
  try {
    if (!process.env.GROQ_API_KEY) {
      throw new Error("GROQ_API_KEY is missing in environment variables.");
    }

    const prompt = `
You are an expert academic teacher who prepares high-quality study notes
for MCA and undergraduate computer science students.

Generate complete, clear and easy-to-understand study notes.

TOPIC: ${topic}
CATEGORY: ${category}
LANGUAGE: ${language}

IMPORTANT FORMATTING RULES:

1. Write in plain text format.
2. DO NOT use Markdown formatting.
3. DO NOT use symbols such as ##, ###, **, __, *, or Markdown bullet points.
4. Use simple headings without special symbols.
5. Use numbered points such as 1., 2., 3.
6. Keep paragraphs short and easy to understand.
7. Explain technical terms in simple language.
8. Use practical examples wherever useful.
9. Do not generate unnecessary introductions or repeated content.
10. Keep the content suitable for MCA university examinations.
11. Follow the requested language: ${language}.
12. Do not include Markdown code fences.

FOLLOW THIS STRUCTURE WHERE APPROPRIATE:

Definition
Give a clear and simple definition of the topic.

Introduction
Explain the topic in simple language.

Why It Is Used
Explain the purpose and importance using numbered points.

Main Features
Explain the important features with proper headings and numbered points.

Working / Architecture
Explain how the concept works, step by step, wherever applicable.

Advantages
Explain the main advantages using numbered points.

Disadvantages
Explain the limitations using numbered points, wherever applicable.

Practical Example
Give a simple real-world or programming example, wherever applicable.

Conclusion
Give a short and meaningful conclusion.

Additional instructions:
- For programming topics, include important concepts, syntax and examples when relevant.
- For theoretical topics, explain concepts in sufficient detail.
- For exam preparation, include important points that students can revise.
- Do not force irrelevant headings if they do not apply to the topic.
- Provide complete notes, not just a short summary.

Return ONLY valid JSON in this exact structure:
{
  "title": "Topic title",
  "content": "Complete study notes as plain text",
  "tags": ["tag1", "tag2", "tag3"]
}
`;

    const completion = await groq.chat.completions.create({
      model: process.env.GROQ_MODEL || "openai/gpt-oss-120b",
      messages: [
        {
          role: "system",
          content:
            "You are an academic study notes generator. Return valid JSON only. The note content must use plain text without Markdown symbols.",
        },
        {
          role: "user",
          content: prompt,
        },
      ],
      temperature: 0.4,
      max_completion_tokens: 4000,
      response_format: {
        type: "json_object",
      },
    });

    const responseText =
      completion.choices?.[0]?.message?.content;

    if (!responseText) {
      throw new Error("AI returned an empty response.");
    }

    const parsed = JSON.parse(responseText);

    if (
      typeof parsed.title !== "string" ||
      typeof parsed.content !== "string" ||
      !parsed.title.trim() ||
      !parsed.content.trim()
    ) {
      throw new Error("AI returned an invalid notes format.");
    }

    const tags = Array.isArray(parsed.tags)
      ? parsed.tags
          .filter((tag) => typeof tag === "string")
          .map((tag) => tag.trim())
          .filter(Boolean)
      : [];

    return {
      title: parsed.title.trim(),
      content: parsed.content.trim(),
      tags,
    };
  } catch (error) {
    console.error("AI Note Generation Error:", error.message);
    throw new Error(
      error.message || "Unable to generate study notes."
    );
  }
};
