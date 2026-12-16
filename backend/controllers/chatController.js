
import mongoose from "mongoose";
import Chat from "../models/Chat.js";
import { generateAIResponse } from "../services/groqService.js";

// ==========================================
// CREATE CHAT
// ==========================================

export const createChat = async (req, res) => {
  try {
    const userId = req.user.uid;

    const title =
      typeof req.body?.title === "string"
        ? req.body.title.trim()
        : "New Chat";

    const chat = await Chat.create({
      userId,
      title: (title || "New Chat").slice(0, 100),
      messages: [],
    });

    console.log("NEW CHAT CREATED:", chat._id.toString());

    return res.status(201).json({
      success: true,
      message: "Chat created successfully.",
      chat,
    });
  } catch (error) {
    console.error("Create Chat Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to create chat.",
    });
  }
};

// ==========================================
// GET ALL CHATS
// ==========================================

export const getChats = async (req, res) => {
  try {
    const userId = req.user.uid;

    const chats = await Chat.find({ userId })
      .select("_id userId title messages createdAt updatedAt")
      .sort({ updatedAt: -1 })
      .lean();

    const formattedChats = chats.map((chat) => {
      const lastMessage =
        chat.messages?.[chat.messages.length - 1];

      return {
        id: chat._id.toString(),
        title: chat.title,
        preview: lastMessage?.content
          ? lastMessage.content.slice(0, 60)
          : "Start a new conversation...",
        time: chat.updatedAt,
        updatedAt: chat.updatedAt,
      };
    });

    return res.status(200).json({
      success: true,
      chats: formattedChats,
    });
  } catch (error) {
    console.error("Get Chats Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to load chats.",
    });
  }
};

// ==========================================
// GET SINGLE CHAT
// ==========================================

export const getChat = async (req, res) => {
  try {
    const userId = req.user.uid;
    const { chatId } = req.params;

    if (!mongoose.Types.ObjectId.isValid(chatId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid chat ID.",
      });
    }

    const chat = await Chat.findOne({
      _id: chatId,
      userId,
    }).lean();

    if (!chat) {
      return res.status(404).json({
        success: false,
        message: "Chat not found.",
      });
    }

    return res.status(200).json({
      success: true,
      chat,
    });
  } catch (error) {
    console.error("Get Chat Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to load chat.",
    });
  }
};

// ==========================================
// SEND MESSAGE TO AI
// ==========================================

export const sendMessage = async (req, res) => {
  try {
    const userId = req.user.uid;
    const { chatId, message } = req.body;

    // Validate chat ID
    if (
      !chatId ||
      !mongoose.Types.ObjectId.isValid(chatId)
    ) {
      return res.status(400).json({
        success: false,
        message: "Valid chat ID is required.",
      });
    }

    // Validate message
    if (
      typeof message !== "string" ||
      !message.trim()
    ) {
      return res.status(400).json({
        success: false,
        message: "Message cannot be empty.",
      });
    }

    const cleanMessage = message.trim();

    if (cleanMessage.length > 10000) {
      return res.status(400).json({
        success: false,
        message: "Message cannot exceed 10,000 characters.",
      });
    }

    // Find only logged-in user's chat
    const chat = await Chat.findOne({
      _id: chatId,
      userId,
    });

    if (!chat) {
      return res.status(404).json({
        success: false,
        message: "Chat not found.",
      });
    }

    // Save user message first
    chat.messages.push({
      role: "user",
      content: cleanMessage,
    });

    // Generate automatic title
    const defaultTitles = [
      "New Chat",
      "New Conversation",
      "Untitled",
    ];

    if (
      !chat.title ||
      defaultTitles.includes(chat.title.trim())
    ) {
      chat.title = cleanMessage.slice(0, 60);
    }

    // Save before calling AI
    await chat.save();

    const savedUserMessage =
      chat.messages[chat.messages.length - 1];

    try {
      // Use latest 20 messages as context
      const recentMessages = chat.messages.slice(-20);

      const aiMessages = recentMessages.map((msg) => ({
        role: msg.role,
        content: msg.content,
      }));

      // Generate AI response
      const aiResponse =
        await generateAIResponse(aiMessages);

      if (
        typeof aiResponse !== "string" ||
        !aiResponse.trim()
      ) {
        throw new Error("AI returned an empty response.");
      }

      // Save AI response
      chat.messages.push({
        role: "assistant",
        content: aiResponse.trim(),
      });

      await chat.save();

      console.log("AI CHAT SAVED SUCCESSFULLY");
      console.log("Chat ID:", chat._id.toString());
      console.log("User ID:", userId);
      console.log("Total Messages:", chat.messages.length);

      return res.status(200).json({
        success: true,
        message: "AI response generated successfully.",

        userMessage: savedUserMessage,

        assistantMessage:
          chat.messages[chat.messages.length - 1],

        chat: {
          _id: chat._id,
          title: chat.title,
          updatedAt: chat.updatedAt,
        },
      });
    } catch (aiError) {
      console.error("AI Generation Error:", aiError);

      return res.status(502).json({
        success: false,
        userMessageSaved: true,
        message:
          "Your message was saved, but AI could not generate a response. Please try again.",
      });
    }
  } catch (error) {
    console.error("Send Message Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to process your message.",
    });
  }
};

// ==========================================
// RENAME CHAT
// ==========================================

export const renameChat = async (req, res) => {
  try {
    const userId = req.user.uid;
    const { chatId } = req.params;

    const title =
      typeof req.body?.title === "string"
        ? req.body.title.trim()
        : "";

    if (!mongoose.Types.ObjectId.isValid(chatId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid chat ID.",
      });
    }

    if (!title) {
      return res.status(400).json({
        success: false,
        message: "Chat title is required.",
      });
    }

    const chat = await Chat.findOneAndUpdate(
      {
        _id: chatId,
        userId,
      },
      {
        $set: {
          title: title.slice(0, 100),
        },
      },
      {
        new: true,
        runValidators: true,
      }
    );

    if (!chat) {
      return res.status(404).json({
        success: false,
        message: "Chat not found.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Chat renamed successfully.",
      chat,
    });
  } catch (error) {
    console.error("Rename Chat Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to rename chat.",
    });
  }
};

// ==========================================
// DELETE CHAT
// ==========================================

export const deleteChat = async (req, res) => {
  try {
    const userId = req.user.uid;
    const { chatId } = req.params;

    if (!mongoose.Types.ObjectId.isValid(chatId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid chat ID.",
      });
    }

    const deletedChat = await Chat.findOneAndDelete({
      _id: chatId,
      userId,
    });

    if (!deletedChat) {
      return res.status(404).json({
        success: false,
        message: "Chat not found.",
      });
    }

    console.log("CHAT DELETED:", chatId);

    return res.status(200).json({
      success: true,
      message: "Chat deleted successfully.",
    });
  } catch (error) {
    console.error("Delete Chat Error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to delete chat.",
    });
  }
};
