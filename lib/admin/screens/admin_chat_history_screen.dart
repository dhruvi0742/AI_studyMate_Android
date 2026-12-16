
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/admin_chat_service.dart';

class AdminChatHistoryScreen extends StatefulWidget {
  const AdminChatHistoryScreen({super.key});

  @override
  State<AdminChatHistoryScreen> createState() =>
      _AdminChatHistoryScreenState();
}

class _AdminChatHistoryScreenState
    extends State<AdminChatHistoryScreen> {
  static const Color primary = Color(0xFF7047EB);
  static const Color background = Color(0xFFF7F5FC);

  final AdminChatService _service = AdminChatService();
  final TextEditingController _searchController =
      TextEditingController();

  Timer? _searchTimer;

  List<Map<String, dynamic>> _chats = [];
  Map<String, dynamic> _stats = {};

  bool _loading = true;
  String? _error;

  int _page = 1;
  int _totalPages = 1;
  int _totalChats = 0;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final result = await _service.getChats(
        page: _page,
        limit: 10,
        search: _searchController.text,
      );

      if (!mounted) return;

      final pagination =
          Map<String, dynamic>.from(
        result['pagination'] ?? {},
      );

      setState(() {
        _chats = List<Map<String, dynamic>>.from(
          (result['chats'] ?? []).map(
            (item) => Map<String, dynamic>.from(item),
          ),
        );

        _stats = Map<String, dynamic>.from(
          result['stats'] ?? {},
        );

        _totalChats = _toInt(pagination['total']);
        _totalPages = _toInt(pagination['pages']);
        if (_totalPages < 1) _totalPages = 1;

        _page = _toInt(pagination['page']);
        if (_page < 1) _page = 1;

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();

    _searchTimer = Timer(
      const Duration(milliseconds: 500),
      () {
        _page = 1;
        _loadChats();
      },
    );
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Date unavailable';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _statCard(
    String title,
    dynamic value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: primary.withValues(alpha: 0.10),
            child: Icon(icon, color: primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value?.toString() ?? '0',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatCard(Map<String, dynamic> chat) {
    final studentName =
        chat['studentName']?.toString().trim();

    final name = (studentName == null || studentName.isEmpty)
        ? 'Unknown Student'
        : studentName;

    final email =
        chat['studentEmail']?.toString() ?? '';

    final title =
        chat['title']?.toString() ?? 'New Chat';

    final messages = _toInt(chat['totalMessages']);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          final id = chat['id']?.toString();

          if (id == null || id.isEmpty) return;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminChatDetailScreen(
                chatId: id,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        primary.withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.person_outline,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          email,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: primary,
                  ),
                ],
              ),
              const Divider(height: 22),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _smallInfo(
                    Icons.chat_bubble_outline,
                    '$messages messages',
                  ),
                  _smallInfo(
                    Icons.calendar_today_outlined,
                    _formatDate(chat['updatedAt']),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'AI Chat History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadChats,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadChats,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Student Conversations',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Monitor AI chat sessions created by students.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 18),

            if (!_loading && _error == null) ...[
              GridView.count(
                crossAxisCount:
                    MediaQuery.of(context).size.width > 600
                        ? 4
                        : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.8,
                children: [
                  _statCard(
                    'Total Sessions',
                    _stats['totalSessions'] ?? 0,
                    Icons.forum_outlined,
                  ),
                  _statCard(
                    'Active Students',
                    _stats['activeStudents'] ?? 0,
                    Icons.people_outline,
                  ),
                  _statCard(
                    'Total Messages',
                    _stats['totalMessages'] ?? 0,
                    Icons.message_outlined,
                  ),
                  _statCard(
                    'Avg. Duration',
                    '${_stats['avgSessionSpanMinutes'] ?? 0} min',
                    Icons.timer_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],

            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search student, email or chat...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    _page = 1;
                    _loadChats();
                  },
                  icon: const Icon(Icons.close),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(35),
                child: Center(
                  child: CircularProgressIndicator(
                    color: primary,
                  ),
                ),
              )
            else if (_error != null)
              _buildError()
            else if (_chats.isEmpty)
              const Padding(
                padding: EdgeInsets.all(35),
                child: Column(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 48,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No chat history found.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All Conversations',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$_totalChats sessions',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ..._chats.map(_buildChatCard),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _page > 1
                        ? () {
                            _page--;
                            _loadChats();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Page $_page of $_totalPages'),
                  IconButton(
                    onPressed: _page < _totalPages
                        ? () {
                            _page++;
                            _loadChats();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _loadChats,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// ADMIN CHAT DETAIL SCREEN
// ======================================================

class AdminChatDetailScreen extends StatefulWidget {
  final String chatId;

  const AdminChatDetailScreen({
    super.key,
    required this.chatId,
  });

  @override
  State<AdminChatDetailScreen> createState() =>
      _AdminChatDetailScreenState();
}

class _AdminChatDetailScreenState
    extends State<AdminChatDetailScreen> {
  static const Color primary = Color(0xFF7047EB);

  final AdminChatService _service = AdminChatService();

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _chat;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _service.getChatDetail(widget.chatId);

      if (!mounted) return;

      setState(() {
        _chat = Map<String, dynamic>.from(
          result['chat'] ?? {},
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '';

    final local = date.toLocal();

    return '${local.day}/${local.month}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _messageBubble(Map<String, dynamic> message) {
    final role = message['role']?.toString() ?? 'user';
    final isUser = role == 'user';
    final content = message['content']?.toString() ?? '';

    return Align(
      alignment:
          isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? primary : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: isUser
              ? null
              : Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isUser ? 'Student' : 'AI StudyMate',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isUser ? Colors.white70 : primary,
              ),
            ),
            const SizedBox(height: 7),
            SelectableText(
              content,
              style: TextStyle(
                color: isUser ? Colors.white : Colors.black87,
                height: 1.45,
              ),
            ),
            if (message['createdAt'] != null) ...[
              const SizedBox(height: 7),
              Text(
                _formatDate(message['createdAt']),
                style: TextStyle(
                  fontSize: 10,
                  color: isUser ? Colors.white70 : Colors.grey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = _chat?['student'] is Map
        ? Map<String, dynamic>.from(_chat!['student'])
        : <String, dynamic>{};

    final messages = List<Map<String, dynamic>>.from(
      (_chat?['messages'] ?? []).map(
        (item) => Map<String, dynamic>.from(item),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text('Chat Details'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadDetail,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: primary),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadDetail,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      color: Colors.white,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student['name']?.toString() ??
                                'Unknown Student',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            student['email']?.toString() ?? '',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const Divider(height: 22),
                          Text(
                            _chat?['title']?.toString() ?? 'New Chat',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${_chat?['totalMessages'] ?? messages.length} messages',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: messages.isEmpty
                          ? const Center(
                              child: Text('No messages in this chat.'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: messages.length,
                              itemBuilder: (context, index) {
                                return _messageBubble(
                                  messages[index],
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}
