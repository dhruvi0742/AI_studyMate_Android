
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/ai_chat_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? time,
  }) : time = time ?? DateTime.now();

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: json['content']?.toString() ?? '',
      isUser: json['role'] == 'user',
      time: DateTime.tryParse(
            json['createdAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}

class ChatSession {
  final String id;
  String title;
  List<ChatMessage> messages;
  DateTime updatedAt;

  ChatSession({
    required this.id,
    required this.title,
    List<ChatMessage>? messages,
    DateTime? updatedAt,
  })  : messages = messages ?? [],
        updatedAt = updatedAt ?? DateTime.now();

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] as List? ?? [];

    return ChatSession(
      id: (json['id'] ?? json['_id']).toString(),
      title: json['title']?.toString() ?? 'New Chat',
      messages: rawMessages
          .whereType<Map>()
          .map(
            (item) => ChatMessage.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      updatedAt: DateTime.tryParse(
            json['updatedAt']?.toString() ??
                json['time']?.toString() ??
                '',
          ) ??
          DateTime.now(),
    );
  }
}

class AIChatScreen extends StatefulWidget {
  const AIChatScreen({super.key});

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen> {
  final Color primary = const Color(0xFF7047EB);
  final Color background = const Color(0xFFF8F7FC);

  final TextEditingController messageController =
      TextEditingController();

  final ScrollController scrollController =
      ScrollController();

  final GlobalKey<ScaffoldState> scaffoldKey =
      GlobalKey<ScaffoldState>();

  final List<ChatSession> conversations = [];

  String? selectedChatId;

  bool isTyping = false;
  bool isLoading = true;
  bool isCreatingChat = false;

  String? loadError;

  // LOGGED-IN FIREBASE USER
  User? get loggedInUser => FirebaseAuth.instance.currentUser;

  String get loggedInUserName {
    final name = loggedInUser?.displayName?.trim();

    if (name != null && name.isNotEmpty) {
      return name;
    }

    final email = loggedInUser?.email;

    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }

    return 'Student';
  }

  String get loggedInUserEmail {
    return loggedInUser?.email ?? 'AI StudyMate User';
  }

  String get loggedInUserInitial {
    final name = loggedInUserName.trim();
    return name.isNotEmpty ? name[0].toUpperCase() : 'S';
  }

  String? get loggedInUserPhoto {
    final photo = loggedInUser?.photoURL;
    return photo != null && photo.isNotEmpty ? photo : null;
  }

  ChatSession? get currentChat {
    for (final chat in conversations) {
      if (chat.id == selectedChatId) return chat;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    loadChatHistory();
  }

  // LOAD HISTORY WITHOUT OPENING OLD CHAT
  Future<void> loadChatHistory() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        loadError = null;
        selectedChatId = null;
        isTyping = false;
      });
    }

    try {
      final chats = await AIChatService.getChats();

      final loadedChats = chats
          .map((item) => ChatSession.fromJson(item))
          .toList();

      if (!mounted) return;

      setState(() {
        conversations
          ..clear()
          ..addAll(loadedChats);

        // Keep chat area blank on app opening.
        selectedChatId = null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        selectedChatId = null;
        loadError = e.toString();
      });
    }
  }

  // CREATE NEW CHAT IN MONGODB
  Future<void> createNewChat() async {
    if (isCreatingChat) return;

    setState(() {
      isCreatingChat = true;
      isTyping = false;
    });

    messageController.clear();

    try {
      final result = await AIChatService.createChat();
      final chat = ChatSession.fromJson(result);

      if (!mounted) return;

      setState(() {
        conversations.removeWhere(
          (item) => item.id == chat.id,
        );

        conversations.insert(0, chat);
        selectedChatId = chat.id;
        isTyping = false;
        isCreatingChat = false;
        loadError = null;
      });

      scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isCreatingChat = false;
        loadError = e.toString();
      });

      showMessage('Unable to create chat: $e');
    }
  }

  // SELECT CHAT FROM HISTORY
  Future<void> selectChat(String chatId) async {
    setState(() {
      selectedChatId = chatId;
      isTyping = false;
    });

    messageController.clear();

    try {
      final result = await AIChatService.getChat(chatId);

      final loadedChat = ChatSession.fromJson(
        Map<String, dynamic>.from(result),
      );

      if (!mounted || selectedChatId != chatId) return;

      setState(() {
        final index = conversations.indexWhere(
          (item) => item.id == chatId,
        );

        if (index != -1) {
          conversations[index] = loadedChat;
        }
      });

      scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to load conversation: $e');
    }
  }

  // SEND MESSAGE TO AI
  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    final chat = currentChat;

    if (text.isEmpty || chat == null || isTyping) return;

    if (text.length > 10000) {
      showMessage('Message cannot exceed 10,000 characters.');
      return;
    }

    final chatId = chat.id;

    setState(() {
      chat.messages.add(
        ChatMessage(
          text: text,
          isUser: true,
        ),
      );

      isTyping = true;
    });

    messageController.clear();
    scrollToBottom();

    try {
      final response = await AIChatService.sendMessage(
        chatId: chatId,
        message: text,
      );

      if (!mounted) return;

      final assistantData = response['assistantMessage'];

      if (assistantData is! Map) {
        throw Exception('AI response was not received.');
      }

      final assistantMessage = ChatMessage.fromJson(
        Map<String, dynamic>.from(assistantData),
      );

      setState(() {
        final updatedChat = conversations.firstWhere(
          (item) => item.id == chatId,
        );

        updatedChat.messages.add(assistantMessage);

        final chatData = response['chat'];

        if (chatData is Map && chatData['title'] != null) {
          updatedChat.title = chatData['title'].toString();
        }

        updatedChat.updatedAt = DateTime.now();

        conversations.remove(updatedChat);
        conversations.insert(0, updatedChat);
      });
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to get AI response: $e');
    } finally {
      if (mounted) {
        setState(() {
          isTyping = false;
        });

        scrollToBottom();
      }
    }
  }

  // RENAME CHAT
  Future<void> renameChat(ChatSession chat) async {
    final controller = TextEditingController(text: chat.title);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Chat'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 100,
          decoration: const InputDecoration(
            hintText: 'Enter chat name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim(),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (!mounted || result == null || result.isEmpty) return;

    try {
      await AIChatService.renameChat(
        chatId: chat.id,
        title: result,
      );

      if (!mounted) return;

      setState(() {
        chat.title = result;
      });

      showMessage('Chat renamed successfully.');
    } catch (e) {
      showMessage('Unable to rename chat: $e');
    }
  }

  // DELETE CHAT
  Future<void> deleteChat(ChatSession chat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Chat?'),
        content: const Text(
          'This conversation will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await AIChatService.deleteChat(chat.id);

      if (!mounted) return;

      setState(() {
        conversations.removeWhere(
          (item) => item.id == chat.id,
        );

        if (selectedChatId == chat.id) {
          selectedChatId = null;
          isTyping = false;
        }
      });

      // Do not automatically open another old chat.
      showMessage('Chat deleted successfully.');
    } catch (e) {
      showMessage('Unable to delete chat: $e');
    }
  }

  // CLEAR CURRENT CHAT
  Future<void> clearCurrentChat() async {
    final chat = currentChat;
    if (chat == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Chat?'),
        content: const Text(
          'The current conversation will be deleted and a new chat will be created.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await AIChatService.deleteChat(chat.id);

      if (!mounted) return;

      setState(() {
        conversations.removeWhere(
          (item) => item.id == chat.id,
        );
        selectedChatId = null;
        isTyping = false;
      });

      await createNewChat();
    } catch (e) {
      showMessage('Unable to clear chat: $e');
    }
  }

  // SHOW MESSAGE
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // AUTOMATIC SCROLL
  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // FORMAT MESSAGE TIME
  String formatTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 650;

        return Scaffold(
          key: scaffoldKey,
          backgroundColor: background,
          drawer: isWide
              ? null
              : Drawer(
                  width: 290,
                  child: SafeArea(child: buildSidebar()),
                ),
          body: SafeArea(
            child: Row(
              children: [
                if (isWide)
                  SizedBox(
                    width: 265,
                    child: buildSidebar(),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      buildHeader(isWide),
                      Expanded(child: buildMessages()),
                      buildInput(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // SIDEBAR
  Widget buildSidebar() {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECE5FF),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.school_rounded,
                    color: primary,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'AI StudyMate',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (MediaQuery.of(context).size.width < 650)
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isCreatingChat
                    ? null
                    : () {
                        createNewChat();

                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                icon: const Icon(Icons.add),
                label: const Text('New Chat'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 25, 18, 12),
            child: Text(
              'CHAT HISTORY',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? Center(
                    child: CircularProgressIndicator(color: primary),
                  )
                : loadError != null && conversations.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off,
                                color: Colors.grey,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Unable to load chats',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: loadChatHistory,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : conversations.isEmpty
                        ? const Center(
                            child: Text(
                              'No conversations yet',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                            itemCount: conversations.length,
                            itemBuilder: (context, index) {
                              final chat = conversations[index];
                              final isSelected =
                                  chat.id == selectedChatId;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 5),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFECE5FF)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.chat_bubble_outline,
                                    size: 19,
                                    color: isSelected
                                        ? primary
                                        : Colors.grey,
                                  ),
                                  title: Text(
                                    chat.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.more_horiz,
                                      size: 20,
                                      color: Colors.grey,
                                    ),
                                    onSelected: (value) {
                                      if (value == 'rename') {
                                        renameChat(chat);
                                      } else if (value == 'delete') {
                                        deleteChat(chat);
                                      }
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                        value: 'rename',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                            ),
                                            SizedBox(width: 8),
                                            Text('Rename'),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: 18,
                                            ),
                                            SizedBox(width: 8),
                                            Text('Delete'),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () {
                                    selectChat(chat.id);

                                    if (Navigator.canPop(context)) {
                                      Navigator.pop(context);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
          ),
          const Divider(height: 1),

          // LOGGED-IN USER DETAILS
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFFECE5FF),
                  backgroundImage: loggedInUserPhoto != null
                      ? NetworkImage(loggedInUserPhoto!)
                      : null,
                  child: loggedInUserPhoto == null
                      ? Text(
                          loggedInUserInitial,
                          style: const TextStyle(
                            color: Color(0xFF7047EB),
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loggedInUserName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        loggedInUserEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // CHAT HEADER
  Widget buildHeader(bool isWide) {
    return Container(
      height: 65,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFEEEEEE)),
        ),
      ),
      child: Row(
        children: [
          if (!isWide)
            Builder(
              builder: (context) => IconButton(
                onPressed: () {
                  scaffoldKey.currentState?.openDrawer();
                },
                icon: const Icon(Icons.menu),
              ),
            ),
          Container(
            height: 39,
            width: 39,
            decoration: BoxDecoration(
              color: const Color(0xFFECE5FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.smart_toy_rounded, color: primary),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI StudyMate',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: Colors.green,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Your Learning Assistant',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Clear current chat',
            onPressed: currentChat == null || isTyping
                ? null
                : clearCurrentChat,
            icon: const Icon(
              Icons.delete_sweep_outlined,
              color: Colors.grey,
            ),
          ),
          IconButton(
            tooltip: 'New Chat',
            onPressed: isCreatingChat ? null : createNewChat,
            icon: Icon(Icons.add_circle_outline, color: primary),
          ),
        ],
      ),
    );
  }

  // CHAT MESSAGES
  Widget buildMessages() {
    final chat = currentChat;

    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: primary),
      );
    }

    if (chat == null) {
      // Blank area until user clicks New Chat or old history.
      return const SizedBox.expand();
    }

    if (chat.messages.isEmpty && !isTyping) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.smart_toy_rounded,
                color: primary,
                size: 48,
              ),
              const SizedBox(height: 15),
              const Text(
                'Hello! Welcome to AI StudyMate.',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ask me about programming, subjects, assignments, exams and more.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: chat.messages.length + (isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (isTyping && index == chat.messages.length) {
          return buildTypingIndicator();
        }

        return buildMessageBubble(chat.messages[index]);
      },
    );
  }

  // MARKDOWN MESSAGE BUBBLE
  Widget buildMessageBubble(ChatMessage message) {
    final markdownStyle = MarkdownStyleSheet.fromTheme(
      Theme.of(context),
    ).copyWith(
      p: const TextStyle(
        fontSize: 14,
        height: 1.6,
        color: Colors.black87,
      ),
      h1: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      h2: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      h3: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      strong: const TextStyle(
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      em: const TextStyle(
        fontStyle: FontStyle.italic,
      ),
      listBullet: const TextStyle(
        fontSize: 14,
        color: Colors.black87,
      ),
      code: const TextStyle(
        fontSize: 13,
        color: Color(0xFF7047EB),
        backgroundColor: Color(0xFFF0ECFA),
      ),
      codeblockDecoration: BoxDecoration(
        color: const Color(0xFFF3F1F8),
        borderRadius: BorderRadius.circular(10),
      ),
      blockquoteDecoration: const BoxDecoration(
        border: Border(
          left: BorderSide(
            color: Color(0xFF7047EB),
            width: 3,
          ),
        ),
      ),
      tableBorder: TableBorder.all(
        color: Color(0xFFE0DCEC),
        width: 1,
      ),
      tableHead: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 13,
        color: Colors.black87,
      ),
      tableBody: const TextStyle(
        fontSize: 12,
        color: Colors.black87,
      ),
      tableCellsPadding: const EdgeInsets.all(8),
    );

    return Align(
      alignment: message.isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 15),
        child: Column(
          crossAxisAlignment: message.isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: message.isUser ? primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(
                    message.isUser ? 18 : 4,
                  ),
                  bottomRight: Radius.circular(
                    message.isUser ? 4 : 18,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: message.isUser
                  ? SelectableText(
                      message.text,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Colors.white,
                      ),
                    )
                  : MarkdownBody(
                      data: message.text,
                      extensionSet: md.ExtensionSet.gitHubFlavored,
                      styleSheet: markdownStyle,
                      softLineBreak: true,
                      selectable: true,
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              formatTime(message.time),
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TYPING INDICATOR
  Widget buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: primary,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'AI is typing...',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MESSAGE INPUT
  Widget buildInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFEEEEEE)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: messageController,
                minLines: 1,
                maxLines: 5,
                enabled: !isTyping && currentChat != null,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Ask anything about your studies...',
                  filled: true,
                  fillColor: const Color(0xFFF5F3FA),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: IconButton(
                onPressed: isTyping || currentChat == null
                    ? null
                    : sendMessage,
                icon: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
