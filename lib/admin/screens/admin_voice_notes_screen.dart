
import 'package:flutter/material.dart';

import '../services/admin_voice_note_service.dart';
import 'admin_voice_note_detail_screen.dart';

class AdminVoiceNotesScreen extends StatefulWidget {
  const AdminVoiceNotesScreen({super.key});

  @override
  State<AdminVoiceNotesScreen> createState() =>
      _AdminVoiceNotesScreenState();
}

class _AdminVoiceNotesScreenState extends State<AdminVoiceNotesScreen> {
  final AdminVoiceNoteService _service = AdminVoiceNoteService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _error;

  List<dynamic> _voiceNotes = [];
  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _pagination = {};

  int _page = 1;
  final int _limit = 8;
  String _search = '';
  String _status = 'all';

  @override
  void initState() {
    super.initState();
    _loadVoiceNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVoiceNotes({bool refresh = false}) async {
    if (refresh) _page = 1;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _service.getVoiceNotes(
        page: _page,
        limit: _limit,
        search: _search,
        status: _status,
      );

      if (!mounted) return;

      setState(() {
        _voiceNotes = result['voiceNotes'] is List
            ? result['voiceNotes']
            : [];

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
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _searchNotes() async {
    _search = _searchController.text.trim();
    _page = 1;
    await _loadVoiceNotes();
  }

  Future<void> _changeStatus(String? value) async {
    if (value == null) return;

    setState(() {
      _status = value;
      _page = 1;
    });

    await _loadVoiceNotes();
  }

  Future<void> _changePage(int page) async {
    final totalPages =
        (_pagination['pages'] as num?)?.toInt() ?? 1;

    if (page < 1 || page > totalPages) return;

    setState(() => _page = page);
    await _loadVoiceNotes();
  }

  Future<void> _openDetail(String id) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminVoiceNoteDetailScreen(
          voiceNoteId: id,
        ),
      ),
    );

    if (deleted == true && mounted) {
      await _loadVoiceNotes();
    }
  }

  String _number(dynamic value) {
    return (value as num?)?.toInt().toString() ?? '0';
  }

  String _formatDuration(dynamic value) {
    final seconds = (value as num?)?.toInt() ?? 0;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }

    return '${minutes}m ${remainingSeconds}s';
  }

  String _formatBytes(dynamic value) {
    final bytes = (value as num?)?.toDouble() ?? 0;

    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${bytes.toInt()} B';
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text(
          'Voice Notes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF25213A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading
                ? null
                : () => _loadVoiceNotes(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadVoiceNotes(refresh: true),
        child: _isLoading && _voiceNotes.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _voiceNotes.isEmpty
                ? _buildError()
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildStats(),
                      const SizedBox(height: 20),
                      _buildSearch(),
                      const SizedBox(height: 12),
                      _buildStatusFilter(),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'All Voice Notes',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${_pagination['total'] ?? _voiceNotes.length} notes',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_error != null) _buildInlineError(),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (_voiceNotes.isEmpty)
                        _buildEmpty()
                      else
                        ..._voiceNotes.map((item) {
                          final note =
                              Map<String, dynamic>.from(item as Map);
                          return _buildVoiceNoteCard(note);
                        }),
                      const SizedBox(height: 16),
                      if (_voiceNotes.isNotEmpty) _buildPagination(),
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
      childAspectRatio: 1.55,
      children: [
        _statCard(
          'Total Recordings',
          _number(_stats['totalVoiceNotes']),
          Icons.mic_none,
          const Color(0xFF6C35DE),
        ),
        _statCard(
          'Completed',
          _number(_stats['completed']),
          Icons.check_circle_outline,
          Colors.green,
        ),
        _statCard(
          'Processing',
          _number(_stats['processing']),
          Icons.hourglass_top,
          Colors.orange,
        ),
        _statCard(
          'Failed',
          _number(_stats['failed']),
          Icons.error_outline,
          Colors.red,
        ),
        _statCard(
          'This Week',
          _number(_stats['thisWeek']),
          Icons.calendar_month,
          Colors.blue,
        ),
        _statCard(
          'Active Writers',
          _number(_stats['activeWriters']),
          Icons.people_outline,
          Colors.teal,
        ),
        _statCard(
          'Total Duration',
          _formatDuration(_stats['totalDurationSeconds']),
          Icons.timer_outlined,
          Colors.deepPurple,
        ),
        _statCard(
          'Listening Time',
          _formatDuration(_stats['totalListeningSeconds']),
          Icons.headphones,
          Colors.indigo,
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
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 23),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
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
        hintText: 'Search title, student or category...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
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

  Widget _buildStatusFilter() {
    return DropdownButtonFormField<String>(
      initialValue: _status,
      decoration: InputDecoration(
        labelText: 'Filter by status',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All Status')),
        DropdownMenuItem(value: 'completed', child: Text('Completed')),
        DropdownMenuItem(value: 'processing', child: Text('Processing')),
        DropdownMenuItem(value: 'failed', child: Text('Failed')),
      ],
      onChanged: _isLoading ? null : _changeStatus,
    );
  }

  Widget _buildVoiceNoteCard(Map<String, dynamic> note) {
    final photo = note['studentPhotoURL']?.toString() ?? '';
    final status = note['status']?.toString() ?? 'processing';
    final color = _statusColor(status);
    final studentName =
        note['studentName']?.toString() ?? 'Unknown Student';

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
        onTap: () => _openDetail(note['id'].toString()),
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
                        Text(
                          note['studentEmail']?.toString() ?? '',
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
                  _statusChip(status, color),
                ],
              ),
              const Divider(height: 22),
              Text(
                note['title']?.toString() ?? 'Untitled recording',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                note['category']?.toString() ?? 'Other',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _metadata(
                    Icons.timer_outlined,
                    _formatDuration(note['durationSeconds']),
                  ),
                  _metadata(
                    Icons.storage_outlined,
                    _formatBytes(note['fileSize']),
                  ),
                  _metadata(
                    Icons.calendar_today,
                    _formatDate(note['createdAt']),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _availability(
                    'Transcript',
                    note['hasTranscript'] == true,
                  ),
                  _availability(
                    'Summary',
                    note['hasSummary'] == true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Spacer(),
                  const Text(
                    'View Details',
                    style: TextStyle(
                      color: Color(0xFF6C35DE),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 5),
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

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'failed':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget _statusChip(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _metadata(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _availability(String label, bool available) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          available ? Icons.check_circle : Icons.remove_circle_outline,
          size: 14,
          color: available ? Colors.green : Colors.grey,
        ),
        const SizedBox(width: 4),
        Text(
          '$label ${available ? 'Available' : 'Not available'}',
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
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
        const SizedBox(width: 12),
        Text(
          '$currentPage / $totalPages',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 12),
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
          Icon(Icons.mic_none, size: 55, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'No voice notes found.',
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
            onPressed: () => _loadVoiceNotes(refresh: true),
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
