import 'package:flutter/material.dart';

import '../services/admin_pdf_service.dart';

class AdminPdfSummaryDetailScreen extends StatefulWidget {
  final String summaryId;

  const AdminPdfSummaryDetailScreen({
    super.key,
    required this.summaryId,
  });

  @override
  State<AdminPdfSummaryDetailScreen> createState() =>
      _AdminPdfSummaryDetailScreenState();
}

class _AdminPdfSummaryDetailScreenState
    extends State<AdminPdfSummaryDetailScreen> {
  static const Color primary = Color(0xFF7047EB);
  static const Color background = Color(0xFFF7F5FC);

  final AdminPdfService _service = AdminPdfService();

  Map<String, dynamic>? _summary;
  bool _isLoading = true;
  String? _error;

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
      final result = await _service.getPdfSummaryDetail(
        widget.summaryId,
      );

      if (!mounted) return;

      setState(() {
        _summary = Map<String, dynamic>.from(
          result['summary'] ?? {},
        );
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

  int _number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatBytes(dynamic value) {
    final bytes = _number(value).toDouble();

    if (bytes < 1024) return '${bytes.toStringAsFixed(0)} B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Not available';

    final date = DateTime.tryParse(value.toString())?.toLocal();

    if (date == null) return 'Not available';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'processing':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 22),
      child: Row(
        children: [
          Icon(icon, color: primary, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF25213A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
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
            child: Text(
              value.isEmpty ? 'Not available' : value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationCard() {
    final item = _summary!;

    final status = item['status']?.toString() ?? 'processing';
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.picture_as_pdf,
                color: Colors.red,
                size: 35,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item['originalName']?.toString() ?? 'Untitled PDF',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          const Divider(height: 25),
          _infoRow(
            'Student',
            item['studentName']?.toString() ?? '',
          ),
          _infoRow(
            'Email',
            item['studentEmail']?.toString() ?? '',
          ),
          _infoRow(
            'PDF Size',
            _formatBytes(item['fileSize']),
          ),
          _infoRow(
            'Pages',
            '${_number(item['pages'])}',
          ),
          _infoRow(
            'Uploaded',
            _formatDate(item['createdAt']),
          ),
          _infoRow(
            'Updated',
            _formatDate(item['updatedAt']),
          ),
        ],
      ),
    );
  }

  Widget _buildTextCard(String content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: SelectableText(
        content,
        style: const TextStyle(
          fontSize: 14,
          height: 1.7,
          color: Color(0xFF383347),
        ),
      ),
    );
  }

  Widget _buildBulletList(List<dynamic> items) {
    if (items.isEmpty) {
      return _buildTextCard('No information available.');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Icon(
                    Icons.circle,
                    size: 7,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(
                    item.toString(),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContent() {
    final item = _summary!;

    final status = item['status']?.toString() ?? 'processing';
    final summaryText = item['summary']?.toString() ?? '';

    final importantPoints = List<dynamic>.from(
      item['importantPoints'] ?? [],
    );

    final keyTopics = List<dynamic>.from(
      item['keyTopics'] ?? [],
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInformationCard(),

        if (status == 'failed' &&
            (item['errorMessage']?.toString().isNotEmpty ?? false)) ...[
          _sectionTitle(
            'Processing Error',
            Icons.error_outline,
          ),
          _buildTextCard(
            item['errorMessage'].toString(),
          ),
        ],

        if (status == 'processing') ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Row(
              children: [
                Icon(Icons.hourglass_top, color: Colors.orange),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This PDF summary is still processing. '
                    'Please refresh later to check the result.',
                  ),
                ),
              ],
            ),
          ),
        ],

        if (status == 'completed') ...[
          _sectionTitle(
            'AI Generated Summary',
            Icons.auto_awesome,
          ),
          _buildTextCard(
            summaryText.isEmpty
                ? 'No summary content available.'
                : summaryText,
          ),

          _sectionTitle(
            'Important Points',
            Icons.star_outline,
          ),
          _buildBulletList(importantPoints),

          _sectionTitle(
            'Key Topics',
            Icons.topic_outlined,
          ),
          _buildBulletList(keyTopics),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        title: const Text(
          'PDF Summary Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadDetail,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primary),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 50,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),
                        FilledButton.icon(
                          onPressed: _loadDetail,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _summary == null
                  ? const Center(
                      child: Text('PDF summary not found.'),
                    )
                  : _buildContent(),
    );
  }
}