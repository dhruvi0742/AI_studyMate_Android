
import 'package:flutter/material.dart';

import '../services/admin_note_service.dart';
import 'admin_note_detail_screen.dart';

class AdminNotesScreen extends StatefulWidget {
  const AdminNotesScreen({super.key});

  @override
  State<AdminNotesScreen> createState() => _AdminNotesScreenState();
}

class _AdminNotesScreenState extends State<AdminNotesScreen> {
  final AdminNoteService _service = AdminNoteService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _error;

  List<dynamic> _notes = [];
  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _pagination = {};

  int _page = 1;
  final int _limit = 9;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _service.getNotes(
        page: _page,
        limit: _limit,
        search: _search,
      );

      if (!mounted) return;

      setState(() {
        _notes = result['notes'] is List ? result['notes'] : [];
        _stats = result['stats'] is Map
            ? Map<String, dynamic>.from(result['stats'])
            : {};
        _pagination = result['pagination'] is Map
            ? Map<String, dynamic>.from(result['pagination'])
            : {};
        _page = (_pagination['page'] as num?)?.toInt() ?? _page;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _searchNotes() async {
    _search = _searchController.text.trim();
    _page = 1;
    await _loadNotes();
  }

  Future<void> _openNote(String noteId) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminNoteDetailScreen(noteId: noteId),
      ),
    );

    if (deleted == true && mounted) {
      await _loadNotes();
    }
  }

  Future<void> _changePage(int page) async {
    if (page < 1) return;

    final totalPages =
        (_pagination['pages'] as num?)?.toInt() ?? 1;

    if (page > totalPages) return;

    _page = page;
    await _loadNotes();
  }

  String _formatNumber(dynamic value) {
    final number = (value as num?)?.toInt() ?? 0;
    return number.toString();
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return 'Date unavailable';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF6C35DE);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text(
          'Student Notes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF25213A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : () => _loadNotes(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadNotes(refresh: true),
        child: _isLoading && _notes.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _notes.isEmpty
                ? _buildError()
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildStats(),
                      const SizedBox(height: 20),
                      _buildSearch(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'All Student Notes',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${_pagination['total'] ?? _notes.length} notes',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_error != null) _buildInlineError(),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_notes.isEmpty)
                        _buildEmpty()
                      else
                        ..._notes.map((item) {
                          final note =
                              Map<String, dynamic>.from(item as Map);
                          return _buildNoteCard(note);
                        }),
                      const SizedBox(height: 16),
                      if (_notes.isNotEmpty) _buildPagination(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildStats() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.65,
      children: [
        _statCard(
          'Total Notes',
          _formatNumber(_stats['totalNotes']),
          Icons.note_alt_outlined,
          const Color(0xFF6C35DE),
        ),
        _statCard(
          'This Week',
          _formatNumber(_stats['createdThisWeek']),
          Icons.calendar_month_outlined,
          Colors.blue,
        ),
        _statCard(
          'Active Writers',
          _formatNumber(_stats['activeWriters']),
          Icons.people_outline,
          Colors.green,
        ),
        _statCard(
          'Total Words',
          _formatNumber(_stats['totalWords']),
          Icons.text_fields,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _searchNotes(),
      decoration: InputDecoration(
        hintText: 'Search title, topic, student or category...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          tooltip: 'Search',
          onPressed: _searchNotes,
          icon: const Icon(Icons.arrow_forward),
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFECE8F5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFECE8F5)),
        ),
      ),
    );
  }

  Widget _buildNoteCard(Map<String, dynamic> note) {
    final studentName =
        note['studentName']?.toString() ?? 'Unknown Student';
    final email = note['studentEmail']?.toString() ?? '';
    final title = note['title']?.toString() ?? 'Untitled note';
    final category = note['category']?.toString() ?? 'Other';
    final topic = note['topic']?.toString() ?? '';
    final language = note['language']?.toString() ?? 'English';
    final tags = note['tags'] is List ? note['tags'] as List : [];
    final photo = note['studentPhotoURL']?.toString() ?? '';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFECE8F5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openNote(note['id'].toString()),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: const Color(0xFFEDE7FA),
                    backgroundImage:
                        photo.isNotEmpty ? NetworkImage(photo) : null,
                    child: photo.isEmpty
                        ? const Icon(
                            Icons.person,
                            color: Color(0xFF6C35DE),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          studentName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (email.isNotEmpty)
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (note['isPinned'] == true)
                    const Icon(Icons.push_pin, size: 18, color: Colors.orange),
                  if (note['isFavorite'] == true)
                    const Icon(Icons.favorite, size: 18, color: Colors.red),
                ],
              ),
              const Divider(height: 22),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (topic.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  topic,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _chip(category),
                  _chip(language),
                  _chip('${_formatNumber(note['wordCount'])} words'),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 9),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: tags.take(5).map((tag) {
                    return Text(
                      '#${tag.toString()}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6C35DE),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 13, color: Colors.grey),
                  const SizedBox(width: 5),
                  Text(
                    _formatDate(note['createdAt']),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'View note',
                    style: TextStyle(
                      color: Color(0xFF6C35DE),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: Color(0xFF6C35DE),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EDFA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          color: Color(0xFF6C35DE),
        ),
      ),
    );
  }

  Widget _buildPagination() {
    final totalPages =
        (_pagination['pages'] as num?)?.toInt() ?? 1;
    final currentPage =
        (_pagination['page'] as num?)?.toInt() ?? _page;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: currentPage > 1
              ? () => _changePage(currentPage - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
          label: const Text('Previous'),
        ),
        const SizedBox(width: 14),
        Text(
          '$currentPage / $totalPages',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 14),
        OutlinedButton.icon(
          onPressed: currentPage < totalPages
              ? () => _changePage(currentPage + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
          label: const Text('Next'),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return const Padding(
      padding: EdgeInsets.all(35),
      child: Column(
        children: [
          Icon(Icons.note_alt_outlined, size: 55, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'No student notes found.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        const Icon(Icons.error_outline, size: 50, color: Colors.red),
        const SizedBox(height: 12),
        Center(child: Text(_error ?? 'Something went wrong.')),
        const SizedBox(height: 15),
        Center(
          child: ElevatedButton(
            onPressed: () => _loadNotes(refresh: true),
            child: const Text('Try Again'),
          ),
        ),
      ],
    );
  }

  Widget _buildInlineError() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        _error!,
        style: const TextStyle(color: Colors.red),
      ),
    );
  }
}
