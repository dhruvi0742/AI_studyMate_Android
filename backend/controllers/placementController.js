
import Groq from "groq-sdk";
import { extractPdfText } from "../services/pdfService.js";

// ==========================================
// GROQ CONFIGURATION
// ==========================================

const getGroqClient = () => {
  if (!process.env.GROQ_API_KEY) {
    throw new Error("Groq API key is missing.");
  }

  return new Groq({
    apiKey: process.env.GROQ_API_KEY,
  });
};

const getModel = () =>
  process.env.GROQ_MODEL || "openai/gpt-oss-120b";

// ==========================================
// JSON RESPONSE HELPER
// ==========================================

const parseAIJson = (completion) => {
  const choice = completion?.choices?.[0];

  if (!choice) {
    throw new Error("AI did not return any response.");
  }

  if (choice.finish_reason === "length") {
    throw new Error(
      "AI response was incomplete because the token limit was reached. Please try again."
    );
  }

  const rawResponse = choice.message?.content;

  if (!rawResponse || typeof rawResponse !== "string") {
    throw new Error("AI returned an empty response.");
  }

  let cleaned = rawResponse
    .replace(/```json/gi, "")
    .replace(/```/g, "")
    .trim();

  const start = cleaned.indexOf("{");
  const end = cleaned.lastIndexOf("}");

  if (start === -1 || end === -1 || end <= start) {
    throw new Error("AI returned invalid or incomplete JSON.");
  }

  cleaned = cleaned.substring(start, end + 1);

  try {
    return JSON.parse(cleaned);
  } catch (error) {
    console.error("AI JSON Parsing Failed:", error.message);
    console.error(
      "AI Response Preview:",
      cleaned.substring(0, 500)
    );

    throw new Error(
      "AI generated invalid JSON. Please try again."
    );
  }
};

// ==========================================
// VALIDATE RESUME ANALYSIS
// ==========================================

const validateAnalysis = (analysis) => {
  if (
    !analysis ||
    typeof analysis !== "object" ||
    !Array.isArray(analysis.skills) ||
    !Array.isArray(analysis.education) ||
    !Array.isArray(analysis.projects)
  ) {
    throw new Error(
      "Invalid resume analysis. Please upload your resume again."
    );
  }

  return analysis;
};

// ==========================================
// VALIDATE MCQ QUESTIONS
// ==========================================

const validateMCQQuestions = (questions) => {
  if (!Array.isArray(questions)) {
    throw new Error("AI returned an invalid question format.");
  }

  return questions
    .filter((item) =>
      item &&
      typeof item.question === "string" &&
      item.question.trim() &&
      Array.isArray(item.options) &&
      item.options.length === 4 &&
      item.options.every(
        (option) =>
          typeof option === "string" && option.trim()
      ) &&
      Number.isInteger(item.answer) &&
      item.answer >= 0 &&
      item.answer <= 3
    )
    .map((item) => ({
      question: item.question.trim(),
      options: item.options.map((option) => option.trim()),
      answer: item.answer,
      explanation: String(
        item.explanation || "Review the correct answer."
      ).trim(),
    }));
};

// ==========================================
// GENERATE CATEGORY QUESTIONS
// POST /api/placement/questions
// ==========================================

export const generatePlacementQuestions = async (req, res) => {
  try {
    const { category } = req.body;

    const allowedCategories = [
      "Aptitude",
      "Logical Reasoning",
      "English",
      "Computer Knowledge",
      "General Knowledge",
    ];

    if (!allowedCategories.includes(category)) {
      return res.status(400).json({
        success: false,
        message: "Please select a valid category.",
      });
    }

    const questionCount = 20;
    const groq = getGroqClient();

    const completion = await groq.chat.completions.create({
      model: getModel(),

      response_format: {
        type: "json_object",
      },

      messages: [
        {
          role: "system",
          content: `
You are an expert campus placement preparation teacher.

Generate exactly 20 high-quality multiple-choice questions.

Return JSON in this format:

{
  "questions": [
    {
      "question": "Question text",
      "options": [
        "Option A",
        "Option B",
        "Option C",
        "Option D"
      ],
      "answer": 0,
      "explanation": "Simple explanation"
    }
  ]
}

Rules:
1. Generate exactly 20 questions.
2. Exactly 4 options per question.
3. Answer must be an integer from 0 to 3.
4. All answers must be factually correct.
5. Do not repeat questions.
6. Use simple English.
7. Include an explanation for every answer.
8. Return valid JSON only.
`,
        },
        {
          role: "user",
          content: `
Generate exactly ${questionCount} placement-level MCQs
for category: ${category}.

All questions must be different and useful for campus placements.
`,
        },
      ],

      temperature: 0.4,
      max_completion_tokens: 8000,
    });

    const parsed = parseAIJson(completion);

    const questions = validateMCQQuestions(
      parsed.questions
    );

    if (questions.length !== questionCount) {
      throw new Error(
        `AI generated ${questions.length} valid questions instead of 20. Please try again.`
      );
    }

    return res.status(200).json({
      success: true,
      message: "20 placement questions generated successfully.",
      category,
      totalQuestions: questions.length,
      questions,
    });
  } catch (error) {
    console.error("Placement API Error:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to generate placement questions. Please try again.",
      error: error.message,
    });
  }
};

// ==========================================
// ANALYZE RESUME PDF
// POST /api/placement/resume/analyze
// ==========================================

export const analyzeResume = async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: "Please upload your resume PDF.",
      });
    }

    const { text, pages } = await extractPdfText(
      req.file.buffer
    );

    if (!text || text.length < 50) {
      return res.status(400).json({
        success: false,
        message: "Resume does not contain enough readable text.",
      });
    }

    // Resume content is processed temporarily in memory.
    // Raw PDF and raw resume text are not saved in MongoDB.

    const groq = getGroqClient();

    const completion = await groq.chat.completions.create({
      model: getModel(),

      response_format: {
        type: "json_object",
      },

      messages: [
        {
          role: "system",
          content: `
You are an expert resume analyzer and placement mentor.

Analyze the supplied resume carefully.

Return JSON in this exact format:

{
  "name": "",
  "summary": "",
  "skills": [],
  "education": [],
  "projects": [],
  "experience": [],
  "technologies": []
}

Rules:
1. Extract only information present in the resume.
2. Never invent skills, qualifications or experience.
3. Keep each list item short and clear.
4. Include project names and technologies when available.
5. If information is missing, return an empty string or empty array.
6. Use simple English.
7. Return valid JSON only.
`,
        },
        {
          role: "user",
          content: `Analyze this resume:\n\n${text.substring(0, 25000)}`,
        },
      ],

      temperature: 0.2,
      max_completion_tokens: 4000,
    });

    const analysis = validateAnalysis(
      parseAIJson(completion)
    );

    return res.status(200).json({
      success: true,
      message: "Resume analyzed successfully.",
      pages,
      analysis,
    });
  } catch (error) {
    console.error("Resume Analysis Error:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to analyze resume. Please try again.",
      error: error.message,
    });
  }
};

// ==========================================
// GENERATE RESUME-BASED MCQ QUIZ
// POST /api/placement/resume/mcq
// ==========================================

export const generateResumeQuestions = async (req, res) => {
  try {
    const analysis = validateAnalysis(req.body.analysis);

    const groq = getGroqClient();

    const completion = await groq.chat.completions.create({
      model: getModel(),

      response_format: {
        type: "json_object",
      },

      messages: [
        {
          role: "system",
          content: `
You are an expert technical placement interviewer.

Generate exactly 20 MCQs based on the candidate's resume.

Return JSON in this format:

{
  "questions": [
    {
      "question": "",
      "options": ["", "", "", ""],
      "answer": 0,
      "explanation": ""
    }
  ]
}

Rules:
1. Exactly 20 questions.
2. Exactly 4 options per question.
3. Answer must be an integer from 0 to 3.
4. Questions must be based on actual skills,
   education, projects and technologies.
5. Include technical and project-related questions.
6. Do not create questions about skills absent from the resume.
7. Do not repeat questions.
8. Use simple English.
9. Every answer must be factually correct.
10. Include a useful explanation.
11. Return valid JSON only.
`,
        },
        {
          role: "user",
          content: `
Candidate resume analysis:

${JSON.stringify(analysis)}

Generate exactly 20 personalized placement MCQs.
Focus on the candidate's actual technologies and projects.
`,
        },
      ],

      temperature: 0.4,
      max_completion_tokens: 8000,
    });

    const parsed = parseAIJson(completion);

    const questions = validateMCQQuestions(
      parsed.questions
    );

    if (questions.length !== 20) {
      throw new Error(
        `AI generated ${questions.length} valid questions instead of 20. Please try again.`
      );
    }

    return res.status(200).json({
      success: true,
      message: "Resume-based quiz generated successfully.",
      totalQuestions: questions.length,
      questions,
    });
  } catch (error) {
    console.error("Resume MCQ Error:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to generate resume-based quiz.",
      error: error.message,
    });
  }
};

// ==========================================
// GENERATE RESUME-BASED INTERVIEW QUESTIONS
// POST /api/placement/resume/interview
// ==========================================

export const generateResumeInterviewQuestions = async (
  req,
  res
) => {
  try {
    const analysis = validateAnalysis(req.body.analysis);

    const groq = getGroqClient();

    const completion = await groq.chat.completions.create({
      model: getModel(),

      response_format: {
        type: "json_object",
      },

      messages: [
        {
          role: "system",
          content: `
You are an experienced campus placement interviewer.

Generate exactly 20 personalized interview questions
based on the candidate's resume.

Return JSON in this format:

{
  "questions": [
    {
      "question": "",
      "sampleAnswer": "",
      "category": "Technical"
    }
  ]
}

Rules:
1. Exactly 20 questions.
2. Include technical, project-related and HR questions.
3. Questions must relate to the candidate's resume.
4. Do not invent candidate experience or achievements.
5. Sample answers should be clear and beginner-friendly.
6. Use simple English.
7. Keep answers relevant to actual skills.
8. Return valid JSON only.
`,
        },
        {
          role: "user",
          content: `
Candidate resume analysis:

${JSON.stringify(analysis)}

Generate exactly 20 interview questions with sample answers.
Include technical skills, projects and HR preparation.
`,
        },
      ],

      temperature: 0.4,
      max_completion_tokens: 8000,
    });

    const parsed = parseAIJson(completion);

    if (!Array.isArray(parsed.questions)) {
      throw new Error("Invalid interview response.");
    }

    const questions = parsed.questions
      .filter((item) =>
        item &&
        typeof item.question === "string" &&
        item.question.trim() &&
        typeof item.sampleAnswer === "string" &&
        item.sampleAnswer.trim()
      )
      .map((item) => ({
        question: item.question.trim(),
        sampleAnswer: item.sampleAnswer.trim(),
        category: String(
          item.category || "Technical"
        ).trim(),
      }));

    if (questions.length !== 20) {
      throw new Error(
        `AI generated ${questions.length} valid interview questions instead of 20.`
      );
    }

    return res.status(200).json({
      success: true,
      message: "Resume-based interview questions generated successfully.",
      totalQuestions: questions.length,
      questions,
    });
  } catch (error) {
    console.error("Resume Interview Error:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to generate interview questions.",
      error: error.message,
    });
  }
};
