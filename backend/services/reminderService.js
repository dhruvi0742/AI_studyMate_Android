
import cron from "node-cron";
import crypto from "node:crypto";
import { getAuth } from "firebase-admin/auth";

import StudyTask from "../models/StudyTask.js";

import {
  sendStudyReminderEmail,
} from "./emailService.js";

// ============================================================
// TIMEZONE AND SETTINGS
// ============================================================

const TIMEZONE =
  process.env.STUDY_TIMEZONE || "Asia/Kolkata";

const REMINDER_GRACE_MINUTES = 5;
const COMPLETION_TOKEN_EXPIRY_DAYS = 7;

// ============================================================
// DATE / TIME HELPERS
// ============================================================

const getCurrentDateTime = () => {
  const now = new Date();

  const formatter = new Intl.DateTimeFormat("en-GB", {
    timeZone: TIMEZONE,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  });

  const parts = formatter.formatToParts(now);
  const values = {};

  for (const part of parts) {
    if (part.type !== "literal") {
      values[part.type] = part.value;
    }
  }

  let hour = values.hour;

  if (hour === "24") {
    hour = "00";
  }

  return {
    date: `${values.year}-${values.month}-${values.day}`,
    time: `${hour}:${values.minute}`,
  };
};

const normalizeDate = (value) => {
  if (!value) return "";

  if (value instanceof Date) {
    if (Number.isNaN(value.getTime())) return "";

    const parts = new Intl.DateTimeFormat("en-GB", {
      timeZone: TIMEZONE,
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).formatToParts(value);

    const values = {};

    for (const part of parts) {
      if (part.type !== "literal") {
        values[part.type] = part.value;
      }
    }

    return `${values.year}-${values.month}-${values.day}`;
  }

  const input = String(value).trim();

  const isoMatch = input.match(/^(\d{4})-(\d{2})-(\d{2})/);

  if (isoMatch) {
    return `${isoMatch[1]}-${isoMatch[2]}-${isoMatch[3]}`;
  }

  const localMatch = input.match(/^(\d{2})[-/](\d{2})[-/](\d{4})$/);

  if (localMatch) {
    return `${localMatch[3]}-${localMatch[2]}-${localMatch[1]}`;
  }

  return "";
};

const normalizeTime = (value) => {
  if (value === null || value === undefined) return "";

  const input = String(value).trim().toUpperCase();

  const match = input.match(
    /^(\d{1,2}):(\d{2})(?::\d{2})?\s*(AM|PM)?$/
  );

  if (!match) return "";

  let hour = Number(match[1]);
  const minute = Number(match[2]);
  const meridiem = match[3];

  if (minute > 59 || hour > 23) return "";

  if (meridiem) {
    if (hour < 1 || hour > 12) return "";

    if (meridiem === "AM") {
      hour = hour === 12 ? 0 : hour;
    } else {
      hour = hour === 12 ? 12 : hour + 12;
    }
  }

  return `${String(hour).padStart(2, "0")}:${String(
    minute
  ).padStart(2, "0")}`;
};

const getMinuteNumber = (time) => {
  const normalized = normalizeTime(time);

  if (!normalized) return null;

  const [hour, minute] = normalized.split(":").map(Number);

  return hour * 60 + minute;
};

// ============================================================
// SECURE COMPLETION TOKEN
// ============================================================

const generateCompletionToken = () => {
  return crypto.randomBytes(32).toString("hex");
};

const hashCompletionToken = (token) => {
  return crypto
    .createHash("sha256")
    .update(token)
    .digest("hex");
};

const getTokenExpiry = () => {
  const expiry = new Date();

  expiry.setDate(
    expiry.getDate() + COMPLETION_TOKEN_EXPIRY_DAYS
  );

  return expiry;
};

// ============================================================
// MARK EXPIRED TASKS AS MISSED
// IMPORTANT: NEVER AUTOMATICALLY COMPLETE TASKS
// ============================================================

const checkExpiredStudyTasks = async () => {
  try {
    const {
      date: today,
      time: currentTime,
    } = getCurrentDateTime();

    const currentMinute = getMinuteNumber(currentTime);

    console.log(
      `[Study Tasks] Checking expired tasks at ${today} ${currentTime} (${TIMEZONE})`
    );

    const pendingTasks = await StudyTask.find({
      status: "Pending",
    });

    let missedCount = 0;

    for (const task of pendingTasks) {
      try {
        const taskDate = normalizeDate(task.date);
        const taskEndTime = normalizeTime(task.endTime);
        const taskEndMinute = getMinuteNumber(taskEndTime);

        if (!taskDate) continue;

        let isExpired = false;

        if (taskDate < today) {
          isExpired = true;
        } else if (taskDate === today) {
          if (
            taskEndMinute !== null &&
            currentMinute !== null &&
            taskEndMinute <= currentMinute
          ) {
            isExpired = true;
          }
        }

        if (!isExpired) continue;

        const updatedTask = await StudyTask.findOneAndUpdate(
          {
            _id: task._id,
            status: "Pending",
          },
          {
            $set: {
              status: "Missed",
            },
          },
          {
            new: true,
          }
        );

        if (updatedTask) {
          missedCount++;

          console.log(
            `[Study Tasks] Marked as Missed: ${task.title}`
          );
        }
      } catch (error) {
        console.error(
          `[Study Tasks] Failed to process task ${task._id}:`,
          error.message
        );
      }
    }

    console.log(
      `[Study Tasks] Expiry check finished. Missed tasks: ${missedCount}`
    );
  } catch (error) {
    console.error(
      "[Study Tasks] Expiry scheduler error:",
      error.message
    );
  }
};

// ============================================================
// CHECK STUDY EMAIL REMINDERS
// ============================================================

const checkStudyReminders = async () => {
  try {
    const {
      date,
      time,
    } = getCurrentDateTime();

    const currentMinute = getMinuteNumber(time);

    console.log(
      `[Study Reminder] Checking at ${date} ${time} (${TIMEZONE})`
    );

    const tasks = await StudyTask.find({
      status: "Pending",
      reminderEnabled: true,
      emailReminder: true,
      reminderSent: { $ne: true },
    });

    console.log(
      `[Study Reminder] Eligible tasks found: ${tasks.length}`
    );

    if (tasks.length === 0) return;

    const matchingTasks = tasks.filter((task) => {
      const taskDate = normalizeDate(task.date);
      const taskTime = normalizeTime(task.startTime);
      const taskMinute = getMinuteNumber(taskTime);

      if (taskDate !== date) return false;

      if (
        taskMinute === null ||
        currentMinute === null
      ) {
        return false;
      }

      const minutesLate = currentMinute - taskMinute;

      return (
        minutesLate >= 0 &&
        minutesLate <= REMINDER_GRACE_MINUTES
      );
    });

    console.log(
      `[Study Reminder] Matching reminders: ${matchingTasks.length}`
    );

    for (const task of matchingTasks) {
      try {
        console.log(
          `[Study Reminder] Processing: ${task.title} (${task._id})`
        );

        // Get task owner's Firebase account.
        const firebaseUser = await getAuth().getUser(
          String(task.userId)
        );

        const email = firebaseUser.email;

        if (!email) {
          console.error(
            `[Study Reminder] No email found for user ${task.userId}`
          );
          continue;
        }

        // Generate a unique completion token.
        const rawToken = generateCompletionToken();

        const tokenHash = hashCompletionToken(rawToken);

        const tokenExpiry = getTokenExpiry();

        const baseUrl = (
          process.env.BACKEND_PUBLIC_URL || "http://localhost:5000"
        ).replace(/\/+$/, "");

        const completionUrl =
          `${baseUrl}/api/study-planner/email-complete?token=${rawToken}`;

        // Save only the hash and expiry in MongoDB.
        const tokenTask = await StudyTask.findOneAndUpdate(
          {
            _id: task._id,
            status: "Pending",
            reminderSent: { $ne: true },
          },
          {
            $set: {
              completionTokenHash: tokenHash,
              completionTokenExpiresAt: tokenExpiry,
            },
          },
          {
            new: true,
          }
        );

        if (!tokenTask) continue;

        try {
          // Send reminder with secure completion link.
          await sendStudyReminderEmail({
            to: email,
            task: tokenTask,
            completionUrl,
          });

          // Mark reminder as sent only after successful email.
          await StudyTask.updateOne(
            {
              _id: task._id,
              status: "Pending",
            },
            {
              $set: {
                reminderSent: true,
                reminderSentAt: new Date(),
              },
            }
          );

          console.log(
            `[Study Reminder] Email sent successfully for: ${task.title}`
          );
        } catch (emailError) {
          // Remove unused token if email fails.
          await StudyTask.updateOne(
            {
              _id: task._id,
              completionTokenHash: tokenHash,
            },
            {
              $set: {
                completionTokenHash: null,
                completionTokenExpiresAt: null,
              },
            }
          );

          throw emailError;
        }
      } catch (error) {
        console.error(
          `[Study Reminder] Failed for task ${task._id}:`,
          error.message
        );
      }
    }
  } catch (error) {
    console.error(
      "[Study Reminder] Scheduler error:",
      error.message
    );
  }
};

// ============================================================
// START STUDY SCHEDULER
// ============================================================

let schedulerStarted = false;

export const startReminderScheduler = () => {
  if (schedulerStarted) {
    console.log(
      "[Study Scheduler] Scheduler is already running."
    );
    return;
  }

  schedulerStarted = true;

  console.log(
    `[Study Scheduler] Timezone: ${TIMEZONE}`
  );

  // Check expired tasks every minute.
  cron.schedule(
    "* * * * *",
    async () => {
      await checkExpiredStudyTasks();
    },
    {
      timezone: TIMEZONE,
    }
  );

  // Check email reminders every minute.
  cron.schedule(
    "* * * * *",
    async () => {
      await checkStudyReminders();
    },
    {
      timezone: TIMEZONE,
    }
  );

  console.log(
    "[Study Scheduler] Missed-task checking and email reminders are running every minute."
  );

  // Run checks once when backend starts.
  void checkExpiredStudyTasks();
  void checkStudyReminders();
};
