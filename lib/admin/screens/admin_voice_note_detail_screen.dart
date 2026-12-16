
import 'package:flutter/material.dart';

import '../services/admin_voice_note_service.dart';

class AdminVoiceNoteDetailScreen extends StatefulWidget {
  final String voiceNoteId;

  const AdminVoiceNoteDetailScreen({
    super.key,
    required this.voiceNoteId,
  });

  @override
  State<AdminVoiceNoteDetailScreen> createState() =>
      _AdminVoiceNoteDetailScreenState();
}

class _AdminVoiceNoteDetailScreenState
    extends State<AdminVoiceNoteDetailScreen> {
  final AdminVoiceNoteService _service = AdminVoiceNoteService();

  bool _isLoading = true;
  bool _isDeleting = false;
  String? _error;
  Map<String, dynamic>? _note;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _service.getVoiceNoteDetail(
        widget.voiceNoteId,
      );

      if (!mounted) return;

      setState(() {
        _note = result['voiceNote'] is Map
            ? Map<String, dynamic>.from(result['voiceNote'])
            : null;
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

  String _formatDate(dynamic value) {
    if (value == null) return 'Not available';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return 'Not available';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} at '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(dynamic value) {
    final seconds = (value as num?)?.toInt() ?? 0;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;

    if (hours > 0) return '${hours}h ${minutes}m';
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

  Future<void> _deleteVoiceNote() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Voice Note?'),
        content: const Text(
          'This will permanently delete the voice note record '
          'and its audio file, if the file is safely available '
          'in the configured uploads folder. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);

    try {
      final message = await _service.deleteVoiceNote(
        widget.voiceNoteId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() => _isDeleting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text(
          'Voice Note Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF25213A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadDetail,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _note == null
                  ? const Center(child: Text('Voice note not found.'))
                  : _buildContent(),
    );
  }

  Widget _buildContent() {
    final note = _note!;
    final keyPoints =
        note['keyPoints'] is List ? note['keyPoints'] as List : [];

    final status = note['status']?.toString() ?? 'processing';
    final statusColor = status == 'completed'
        ? Colors.green
        : status == 'failed'
            ? Colors.red
            : Colors.orange;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(0xFFEDE7FA),
                    child: Icon(
                      Icons.mic,
                      color: Color(0xFF6C35DE),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      note['title']?.toString() ?? 'Untitled recording',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const Divider(height: 28),
              _infoRow(
                'Student',
                note['studentName'],
              ),
              _infoRow(
                'Email',
                note['studentEmail'],
              ),
              _infoRow(
                'Category',
                note['category'],
              ),
              _infoRow(
                'Original File',
                note['originalName'],
              ),
              _infoRow(
                'File Type',
                note['mimeType'],
              ),
              _infoRow(
                'File Size',
                _formatBytes(note['fileSize']),
              ),
              _infoRow(
                'Duration',
                _formatDuration(note['durationSeconds']),
              ),
              _infoRow(
                'Listening Time',
                _formatDuration(note['listeningSeconds']),
              ),
              _infoRow(
                'Created',
                _formatDate(note['createdAt']),
              ),
              _infoRow(
                'Updated',
                _formatDate(note['updatedAt']),
              ),
              _infoRow(
                'Favorite',
                note['isFavorite'] == true ? 'Yes' : 'No',
              ),
              _infoRow(
                'Pinned',
                note['isPinned'] == true ? 'Yes' : 'No',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if ((note['errorMessage']?.toString() ?? '').isNotEmpty)
          _section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Processing Error',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 10),
                SelectableText(note['errorMessage'].toString()),
              ],
            ),
          ),
        if ((note['transcript']?.toString() ?? '').isNotEmpty) ...[
          _section(
            child: _textSection(
              'Transcript',
              note['transcript'].toString(),
              Icons.text_snippet_outlined,
            ),
          ),
          const SizedBox(height: 16),
        ],
        if ((note['summary']?.toString() ?? '').isNotEmpty) ...[
          _section(
            child: _textSection(
              'AI Summary',
              note['summary'].toString(),
              Icons.summarize_outlined,
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (keyPoints.isNotEmpty)
          _section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: Color(0xFF6C35DE),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Key Points',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                ...keyPoints.asMap().entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Color(0xFF6C35DE),
                          size: 18,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: SelectableText(
                            entry.value.toString(),
                            style: const TextStyle(height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        if ((note['transcript']?.toString() ?? '').isEmpty &&
            (note['summary']?.toString() ?? '').isEmpty &&
            keyPoints.isEmpty)
          _section(
            child: const Text(
              'Transcript, summary and key points are not available for this recording yet.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isDeleting ? null : _deleteVoiceNote,
            icon: _isDeleting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete_outline),
            label: Text(
              _isDeleting ? 'Deleting...' : 'Delete Voice Note',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _section({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: child,
    );
  }

  Widget _textSection(
    String title,
    String content,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFF6C35DE)),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const Divider(height: 24),
        SelectableText(
          content,
          style: const TextStyle(
            fontSize: 14,
            height: 1.7,
            color: Color(0xFF383344),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, dynamic value) {
    final text = value?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: SelectableText(
              text.isNotEmpty ? text : 'Not available',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadDetail,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
