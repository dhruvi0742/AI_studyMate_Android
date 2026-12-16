
import crypto from "node:crypto";
import StudyTask from "../models/StudyTask.js";

/* =========================================================
   GET LOGGED-IN USER ID
========================================================= */

function getUserId(req) {
  return (
    req.firebaseUID ||
    req.firebaseUid ||
    req.user?.uid ||
    req.user?.firebaseUID ||
    req.user?.id ||
    null
  );
}

/* =========================================================
   SECURITY HELPERS
========================================================= */

function hashCompletionToken(token) {
  return crypto
    .createHash("sha256")
    .update(token)
    .digest("hex");
}

function escapeHtml(value = "") {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

/* =========================================================
   CALCULATE MINUTES BETWEEN START & END TIME
========================================================= */

function minutesBetween(start, end) {
  if (!start || !end) return 0;

  const [startHour, startMinute] =
    start.split(":").map(Number);

  const [endHour, endMinute] =
    end.split(":").map(Number);

  let minutes =
    endHour * 60 +
    endMinute -
    (startHour * 60 + startMinute);

  if (minutes < 0) {
    minutes += 24 * 60;
  }

  return minutes;
}

/* =========================================================
   CURRENT DATE/TIME IN STUDY TIMEZONE
========================================================= */

function getCurrentDateTime() {
  const timeZone =
    process.env.STUDY_TIMEZONE || "Asia/Kolkata";

  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).formatToParts(new Date());

  const values = {};

  for (const part of parts) {
    if (part.type !== "literal") {
      values[part.type] = part.value;
    }
  }

  const hour =
    values.hour === "24" ? "00" : values.hour;

  return {
    date: `${values.year}-${values.month}-${values.day}`,
    time: `${hour}:${values.minute}`,
  };
}

/* =========================================================
   MARK EXPIRED TASKS AS MISSED

   Expired tasks must NEVER become Completed automatically.
========================================================= */

async function markMissedTasks(userId) {
  const {
    date: today,
    time: currentTime,
  } = getCurrentDateTime();

  // Previous date tasks become Missed.
  await StudyTask.updateMany(
    {
      userId,
      status: "Pending",
      date: { $lt: today },
    },
    {
      $set: {
        status: "Missed",
      },
    }
  );

  // Today's tasks become Missed after end time.
  await StudyTask.updateMany(
    {
      userId,
      status: "Pending",
      date: today,
      endTime: {
        $exists: true,
        $ne: "",
        $lte: currentTime,
      },
    },
    {
      $set: {
        status: "Missed",
      },
    }
  );
}

/* =========================================================
   1. GET ALL STUDY TASKS
========================================================= */

export const getStudyTasks = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    await markMissedTasks(userId);

    const tasks = await StudyTask.find({
      userId,
    }).sort({
      date: 1,
      startTime: 1,
    });

    return res.status(200).json({
      success: true,
      tasks,
    });
  } catch (error) {
    console.error("GET STUDY TASKS ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to load study tasks.",
      error: error.message,
    });
  }
};

/* =========================================================
   2. CREATE NEW STUDY TASK
========================================================= */

export const createStudyTask = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    const {
      title,
      subject,
      topic,
      date,
      startTime,
      endTime,
      priority,
      notes,
      examDate,
      deadline,
      reminderEnabled,
      emailReminder,
    } = req.body;

    const parseBoolean = (value, fallback = false) => {
      if (value === undefined || value === null) {
        return fallback;
      }

      if (typeof value === "boolean") {
        return value;
      }

      return String(value).toLowerCase() === "true";
    };

    if (!title || !title.trim()) {
      return res.status(400).json({
        success: false,
        message: "Task title is required.",
      });
    }

    if (!subject || !subject.trim()) {
      return res.status(400).json({
        success: false,
        message: "Subject is required.",
      });
    }

    if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      return res.status(400).json({
        success: false,
        message: "Valid study date is required (YYYY-MM-DD).",
      });
    }

    if (!startTime || !endTime) {
      return res.status(400).json({
        success: false,
        message: "Start time and end time are required.",
      });
    }

    if (
      !/^([01]\d|2[0-3]):[0-5]\d$/.test(startTime) ||
      !/^([01]\d|2[0-3]):[0-5]\d$/.test(endTime)
    ) {
      return res.status(400).json({
        success: false,
        message: "Time must use HH:mm format.",
      });
    }

    if (endTime <= startTime) {
      return res.status(400).json({
        success: false,
        message: "End time must be after start time.",
      });
    }

    const task = await StudyTask.create({
      userId,

      title: title.trim(),
      subject: subject.trim(),
      topic: topic?.trim() || "",

      date,
      startTime,
      endTime,

      priority: priority || "Medium",
      notes: notes?.trim() || "",

      status: "Pending",
      completedAt: null,

      examDate: examDate || "",
      deadline: deadline || "",

      reminderEnabled: parseBoolean(reminderEnabled, true),
      emailReminder: parseBoolean(emailReminder, true),

      reminderSent: false,
      reminderSentAt: null,

      completionTokenHash: null,
      completionTokenExpiresAt: null,
    });

    return res.status(201).json({
      success: true,
      message: "Study task created successfully.",
      task,
    });
  } catch (error) {
    console.error("CREATE STUDY TASK ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to create study task.",
      error: error.message,
    });
  }
};

/* =========================================================
   3. UPDATE STUDY TASK
========================================================= */

export const updateStudyTask = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    const { id } = req.params;

    const task = await StudyTask.findOne({
      _id: id,
      userId,
    });

    if (!task) {
      return res.status(404).json({
        success: false,
        message: "Study task not found.",
      });
    }

    // Status and completedAt are deliberately not editable here.
    const allowedFields = [
      "title",
      "subject",
      "topic",
      "date",
      "startTime",
      "endTime",
      "priority",
      "notes",
      "examDate",
      "deadline",
      "reminderEnabled",
      "emailReminder",
    ];

    allowedFields.forEach((field) => {
      if (req.body[field] !== undefined) {
        if (
          field === "reminderEnabled" ||
          field === "emailReminder"
        ) {
          const value = req.body[field];

          task[field] =
            typeof value === "boolean"
              ? value
              : String(value).toLowerCase() === "true";
        } else {
          task[field] = req.body[field];
        }
      }
    });

    const scheduleChanged =
      req.body.date !== undefined ||
      req.body.startTime !== undefined ||
      req.body.endTime !== undefined ||
      req.body.reminderEnabled !== undefined ||
      req.body.emailReminder !== undefined;

    if (scheduleChanged) {
      task.reminderSent = false;
      task.reminderSentAt = null;

      task.completionTokenHash = null;
      task.completionTokenExpiresAt = null;
    }

    if (!task.title || !task.title.trim()) {
      return res.status(400).json({
        success: false,
        message: "Task title is required.",
      });
    }

    if (!task.subject || !task.subject.trim()) {
      return res.status(400).json({
        success: false,
        message: "Subject is required.",
      });
    }

    if (
      !/^\d{4}-\d{2}-\d{2}$/.test(task.date) ||
      !/^([01]\d|2[0-3]):[0-5]\d$/.test(task.startTime) ||
      !/^([01]\d|2[0-3]):[0-5]\d$/.test(task.endTime)
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid date or time format.",
      });
    }

    if (task.endTime <= task.startTime) {
      return res.status(400).json({
        success: false,
        message: "End time must be after start time.",
      });
    }

    await task.save();

    return res.status(200).json({
      success: true,
      message: "Study task updated successfully.",
      task,
    });
  } catch (error) {
    console.error("UPDATE STUDY TASK ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to update study task.",
      error: error.message,
    });
  }
};

/* =========================================================
   4. MARK TASK AS COMPLETED - AUTHENTICATED USER
========================================================= */

export const completeStudyTask = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    const { id } = req.params;

    const task = await StudyTask.findOneAndUpdate(
      {
        _id: id,
        userId,
        status: { $in: ["Pending", "Missed"] },
      },
      {
        $set: {
          status: "Completed",
          completedAt: new Date(),
          completionTokenHash: null,
          completionTokenExpiresAt: null,
        },
      },
      {
        new: true,
      }
    );

    if (!task) {
      return res.status(404).json({
        success: false,
        message: "Study task not found or already completed.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Task marked as completed.",
      task,
    });
  } catch (error) {
    console.error("COMPLETE STUDY TASK ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to complete study task.",
      error: error.message,
    });
  }
};

/* =========================================================
   5. RESCHEDULE STUDY TASK
========================================================= */

export const rescheduleStudyTask = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    const { id } = req.params;
    const { date } = req.body;

    if (!date) {
      return res.status(400).json({
        success: false,
        message: "New study date is required.",
      });
    }

    if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      return res.status(400).json({
        success: false,
        message: "Date must be in YYYY-MM-DD format.",
      });
    }

    const task = await StudyTask.findOneAndUpdate(
      {
        _id: id,
        userId,
      },
      {
        $set: {
          date,
          status: "Pending",
          completedAt: null,

          reminderSent: false,
          reminderSentAt: null,

          completionTokenHash: null,
          completionTokenExpiresAt: null,
        },
      },
      {
        new: true,
        runValidators: true,
      }
    );

    if (!task) {
      return res.status(404).json({
        success: false,
        message: "Study task not found.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Study task rescheduled successfully.",
      task,
    });
  } catch (error) {
    console.error("RESCHEDULE STUDY TASK ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to reschedule study task.",
      error: error.message,
    });
  }
};

/* =========================================================
   6. DELETE STUDY TASK
========================================================= */

export const deleteStudyTask = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    const { id } = req.params;

    const task = await StudyTask.findOneAndDelete({
      _id: id,
      userId,
    });

    if (!task) {
      return res.status(404).json({
        success: false,
        message: "Study task not found.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Study task deleted successfully.",
    });
  } catch (error) {
    console.error("DELETE STUDY TASK ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to delete study task.",
      error: error.message,
    });
  }
};

/* =========================================================
   7. GET STUDY STATISTICS
========================================================= */

export const getStudyStats = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    await markMissedTasks(userId);

    const tasks = await StudyTask.find({
      userId,
    });

    const totalTasks = tasks.length;

    const completedTasks = tasks.filter(
      (task) => task.status === "Completed"
    ).length;

    const pendingTasks = tasks.filter(
      (task) => task.status === "Pending"
    ).length;

    const missedTasks = tasks.filter(
      (task) => task.status === "Missed"
    ).length;

    const totalMinutes = tasks.reduce(
      (total, task) =>
        total + minutesBetween(task.startTime, task.endTime),
      0
    );

    const completedMinutes = tasks
      .filter((task) => task.status === "Completed")
      .reduce(
        (total, task) =>
          total + minutesBetween(task.startTime, task.endTime),
        0
      );

    const completionPercentage =
      totalTasks > 0
        ? Math.round((completedTasks / totalTasks) * 100)
        : 0;

    return res.status(200).json({
      success: true,
      stats: {
        totalTasks,
        completedTasks,
        pendingTasks,
        missedTasks,
        completionPercentage,

        totalStudyHours: Number(
          (totalMinutes / 60).toFixed(1)
        ),

        completedStudyHours: Number(
          (completedMinutes / 60).toFixed(1)
        ),
      },
    });
  } catch (error) {
    console.error("GET STUDY STATS ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to calculate study statistics.",
      error: error.message,
    });
  }
};

/* =========================================================
   8. AI STUDY PLAN USING GROQ
========================================================= */

export const generateAIStudyPlan = async (req, res) => {
  try {
    const userId = getUserId(req);

    if (!userId) {
      return res.status(401).json({
        success: false,
        message: "User not authenticated.",
      });
    }

    const {
      examDate,
      subjects = [],
      dailyHours = 3,
      difficultSubjects = [],
    } = req.body;

    if (!examDate) {
      return res.status(400).json({
        success: false,
        message: "Exam date is required.",
      });
    }

    if (
      !Array.isArray(subjects) ||
      subjects.length === 0
    ) {
      return res.status(400).json({
        success: false,
        message: "At least one subject is required.",
      });
    }

    if (!process.env.GROQ_API_KEY) {
      return res.status(500).json({
        success: false,
        message: "GROQ_API_KEY is missing in backend .env file.",
      });
    }

    const prompt = `
You are an expert academic study planner.

Create a realistic study schedule for a college student.

EXAM DATE:
${examDate}

SUBJECTS:
${subjects.join(", ")}

AVAILABLE STUDY HOURS PER DAY:
${dailyHours}

DIFFICULT / HIGH PRIORITY SUBJECTS:
${
  difficultSubjects.length > 0
    ? difficultSubjects.join(", ")
    : "None"
}

IMPORTANT RULES:

1. Create a study schedule from today until the exam date.
2. Do not schedule more than the available study hours per day.
3. Difficult subjects should receive more study time.
4. Use study sessions between 60 and 90 minutes.
5. Give high priority to difficult subjects.
6. Use realistic study topics.
7. Do not create duplicate sessions for the same subject at the same time.
8. Return ONLY valid JSON.
9. The JSON must contain an array called "plan".
10. Each plan item must contain:
title, subject, topic, date, startTime, endTime, priority, notes.
11. Date format: YYYY-MM-DD.
12. Time format: HH:mm.
13. Priority must be Low, Medium, or High.
`;

    const response = await fetch(
      "https://api.groq.com/openai/v1/chat/completions",
      {
        method: "POST",

        headers: {
          Authorization: `Bearer ${process.env.GROQ_API_KEY}`,
          "Content-Type": "application/json",
        },

        body: JSON.stringify({
          model:
            process.env.GROQ_MODEL ||
            "openai/gpt-oss-120b",

          temperature: 0.2,

          response_format: {
            type: "json_object",
          },

          messages: [
            {
              role: "system",
              content:
                "You are an academic study planning AI. Always return valid JSON.",
            },
            {
              role: "user",
              content: prompt,
            },
          ],
        }),
      }
    );

    const data = await response.json();

    if (!response.ok) {
      console.error("GROQ API ERROR:", data);

      return res.status(502).json({
        success: false,
        message:
          data?.error?.message ||
          "Groq AI service failed.",
      });
    }

    const rawContent =
      data?.choices?.[0]?.message?.content;

    if (!rawContent) {
      return res.status(502).json({
        success: false,
        message: "AI returned an empty response.",
      });
    }

    let parsedData;

    try {
      parsedData = JSON.parse(rawContent);
    } catch {
      const cleanedContent = rawContent
        .replace(/```json/gi, "")
        .replace(/```/g, "")
        .trim();

      try {
        parsedData = JSON.parse(cleanedContent);
      } catch {
        console.error("AI INVALID JSON:", rawContent);

        return res.status(502).json({
          success: false,
          message: "AI returned invalid study plan data.",
        });
      }
    }

    const plan = Array.isArray(parsedData.plan)
      ? parsedData.plan
      : [];

    const cleanPlan = plan
      .filter(
        (item) =>
          item &&
          item.title &&
          item.subject &&
          item.date &&
          item.startTime &&
          item.endTime
      )
      .map((item) => ({
        title: String(item.title).trim(),

        subject: String(item.subject).trim(),

        topic: item.topic
          ? String(item.topic).trim()
          : "",

        date: String(item.date).trim(),

        startTime: String(item.startTime).trim(),

        endTime: String(item.endTime).trim(),

        priority: ["Low", "Medium", "High"].includes(
          item.priority
        )
          ? item.priority
          : "Medium",

        notes: item.notes
          ? String(item.notes).trim()
          : "",
      }));

    return res.status(200).json({
      success: true,
      plan: cleanPlan,
    });
  } catch (error) {
    console.error("GENERATE AI STUDY PLAN ERROR:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to generate AI study plan.",
      error: error.message,
    });
  }
};

/* =========================================================
   9. SHOW EMAIL COMPLETION CONFIRMATION PAGE

   GET only displays confirmation.
   It NEVER completes the task.
========================================================= */

export const showEmailCompletionPage = async (req, res) => {
  try {
    const token = String(req.query.token || "");

    if (!/^[a-f0-9]{64}$/i.test(token)) {
      return res.status(400).send(
        "Invalid or missing completion link."
      );
    }

    const tokenHash = hashCompletionToken(token);

    const task = await StudyTask.findOne({
      completionTokenHash: tokenHash,
      completionTokenExpiresAt: {
        $gt: new Date(),
      },
      status: {
        $in: ["Pending", "Missed"],
      },
    });

    if (!task) {
      return res.status(400).send(`
        <!DOCTYPE html>
        <html>
          <head>
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>Invalid Link - AI StudyMate</title>
          </head>
          <body style="font-family:Arial;text-align:center;padding:40px;background:#f8fafc">
            <h2>Link Expired or Invalid</h2>
            <p>This completion link is no longer valid.</p>
          </body>
        </html>
      `);
    }

    res.set("Cache-Control", "no-store");

    return res.status(200).send(`
      <!DOCTYPE html>
      <html>
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>Complete Study Task - AI StudyMate</title>
        </head>

        <body style="
          margin:0;
          padding:30px 15px;
          font-family:Arial,sans-serif;
          background:#f7f5fc;
          text-align:center;
        ">

          <div style="
            max-width:450px;
            margin:50px auto;
            padding:30px;
            background:white;
            border-radius:16px;
            box-shadow:0 4px 20px rgba(0,0,0,0.08);
          ">

            <h1 style="color:#6c35de">AI StudyMate</h1>

            <h2>Confirm Task Completion</h2>

            <p style="color:#64748b">
              Are you sure you have completed this study task?
            </p>

            <h3>${escapeHtml(task.title)}</h3>

            <p>
              Subject: ${escapeHtml(task.subject)}
            </p>

            <form method="POST" action="/api/study-planner/email-complete">

              <input
                type="hidden"
                name="token"
                value="${escapeHtml(token)}"
              >

              <button
                type="submit"
                style="
                  background:#6c35de;
                  color:white;
                  border:0;
                  padding:15px 25px;
                  border-radius:10px;
                  font-size:16px;
                  font-weight:bold;
                  cursor:pointer;
                "
              >
                Confirm Completion
              </button>

            </form>

          </div>
        </body>
      </html>
    `);
  } catch (error) {
    console.error(
      "EMAIL COMPLETION PAGE ERROR:",
      error.message
    );

    return res.status(500).send(
      "Unable to open completion page."
    );
  }
};

/* =========================================================
   10. COMPLETE TASK USING SECURE EMAIL TOKEN

   Token is single-use and expires automatically.
========================================================= */

export const completeTaskFromEmail = async (req, res) => {
  try {
    const token = String(req.body.token || "");

    if (!/^[a-f0-9]{64}$/i.test(token)) {
      return res.status(400).send(
        "Invalid completion token."
      );
    }

    const tokenHash = hashCompletionToken(token);

    const task = await StudyTask.findOneAndUpdate(
      {
        completionTokenHash: tokenHash,

        completionTokenExpiresAt: {
          $gt: new Date(),
        },

        status: {
          $in: ["Pending", "Missed"],
        },
      },
      {
        $set: {
          status: "Completed",
          completedAt: new Date(),

          completionTokenHash: null,
          completionTokenExpiresAt: null,
        },
      },
      {
        new: true,
      }
    );

    if (!task) {
      return res.status(400).send(`
        <!DOCTYPE html>
        <html>
          <head>
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>Link Invalid - AI StudyMate</title>
          </head>

          <body style="font-family:Arial;text-align:center;padding:40px">
            <h2>Link Expired or Already Used</h2>
            <p>This task may already be completed, or the link has expired.</p>
          </body>
        </html>
      `);
    }

    return res.status(200).send(`
      <!DOCTYPE html>
      <html>
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>Task Completed - AI StudyMate</title>
        </head>

        <body style="
          font-family:Arial,sans-serif;
          background:#f7f5fc;
          text-align:center;
          padding:40px 15px;
        ">

          <div style="
            max-width:450px;
            margin:40px auto;
            padding:30px;
            background:white;
            border-radius:16px;
          ">

            <h1 style="color:#16a34a">
              Task Completed!
            </h1>

            <h2>${escapeHtml(task.title)}</h2>

            <p>
              Your study task has been successfully marked as Completed.
            </p>

            <p style="color:#64748b">
              You can now return to AI StudyMate.
            </p>

          </div>
        </body>
      </html>
    `);
  } catch (error) {
    console.error(
      "EMAIL TASK COMPLETION ERROR:",
      error.message
    );

    return res.status(500).send(
      "Unable to complete study task."
    );
  }
};
