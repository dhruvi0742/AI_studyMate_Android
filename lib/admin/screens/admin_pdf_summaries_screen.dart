import 'package:flutter/material.dart';

import '../services/admin_pdf_service.dart';
import 'admin_pdf_summary_detail_screen.dart';

class AdminPdfSummariesScreen extends StatefulWidget {
  const AdminPdfSummariesScreen({super.key});

  @override
  State<AdminPdfSummariesScreen> createState() =>
      _AdminPdfSummariesScreenState();
}

class _AdminPdfSummariesScreenState
    extends State<AdminPdfSummariesScreen> {
  static const Color primary = Color(0xFF7047EB);
  static const Color background = Color(0xFFF7F5FC);

  final AdminPdfService _service = AdminPdfService();
  final TextEditingController _searchController = TextEditingController();

  Map<String, dynamic> _stats = {};
  List<dynamic> _summaries = [];
  Map<String, dynamic> _pagination = {};

  bool _isLoading = true;
  String? _error;
  String _status = 'all';

  int _page = 1;
  final int _limit = 10;

  @override
  void initState() {
    super.initState();
    _loadSummaries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSummaries({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final result = await _service.getPdfSummaries(
        page: _page,
        limit: _limit,
        search: _searchController.text,
        status: _status,
      );

      if (!mounted) return;

      setState(() {
        _stats = Map<String, dynamic>.from(
          result['stats'] ?? {},
        );

        _summaries = List<dynamic>.from(
          result['summaries'] ?? [],
        );

        _pagination = Map<String, dynamic>.from(
          result['pagination'] ?? {},
        );

        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _search() {
    _page = 1;
    _loadSummaries();
  }

  void _changeStatus(String? value) {
    if (value == null) return;

    setState(() {
      _status = value;
      _page = 1;
    });

    _loadSummaries();
  }

  void _changePage(int page) {
    final totalPages = _number(_pagination['pages'], 1);

    if (page < 1 || page > totalPages) return;

    setState(() {
      _page = page;
    });

    _loadSummaries();
  }

  Future<void> _openDetail(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';

    if (id.isEmpty) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminPdfSummaryDetailScreen(
          summaryId: id,
        ),
      ),
    );

    if (mounted) {
      _loadSummaries(showLoader: false);
    }
  }

  Future<void> _deleteSummary(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    final name = item['originalName']?.toString() ?? 'this PDF';

    if (id.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete PDF Summary?'),
          content: Text(
            'Are you sure you want to delete "$name"?\n\n'
            'Only the saved summary record will be deleted. '
            'The original PDF file is not stored by this admin record.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      final message = await _service.deletePdfSummary(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );

      if (_summaries.length == 1 && _page > 1) {
        _page--;
      }

      _loadSummaries();
    } catch (e) {
      if (!mounted) return;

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

  int _number(dynamic value, [int fallback = 0]) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  String _formatBytes(dynamic value) {
    final bytes = _number(value).toDouble();

    if (bytes <= 0) return '0 B';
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
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString())?.toLocal();

    if (date == null) return 'Date unavailable';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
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

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final total = _number(_stats['totalSummaries']);
    final completed = _number(_stats['completed']);
    final processing = _number(_stats['processing']);
    final failed = _number(_stats['failed']);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Total PDFs',
                '$total',
                Icons.picture_as_pdf_outlined,
                primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Completed',
                '$completed',
                Icons.check_circle_outline,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Processing',
                '$processing',
                Icons.hourglass_top,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Failed',
                '$failed',
                Icons.error_outline,
                Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFECE8F5)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.storage_outlined,
                color: primary,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Total PDF Storage',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                _formatBytes(_stats['totalStorageBytes']),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPdfCard(Map<String, dynamic> item) {
    final name = item['originalName']?.toString() ?? 'Untitled PDF';
    final student = item['studentName']?.toString() ?? 'Unknown user';
    final email = item['studentEmail']?.toString() ?? '';
    final status = item['status']?.toString() ?? 'processing';
    final pages = _number(item['pages']);
    final fileSize = _formatBytes(item['fileSize']);

    final color = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE8F5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.red,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'delete') {
                        _deleteSummary(item);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                student,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  email,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _infoChip(Icons.description_outlined, '$pages pages'),
                  _infoChip(Icons.storage_outlined, fileSize),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _formatDate(item['createdAt']),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'View details',
                    style: TextStyle(
                      color: primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildPagination() {
    final totalPages = _number(_pagination['pages'], 1);
    final total = _number(_pagination['total']);

    if (total == 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Page $_page of $totalPages',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _page > 1
                    ? () => _changePage(_page - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '$_page',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: _page < totalPages
                    ? () => _changePage(_page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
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
          'PDF Summaries',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _loadSummaries(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadSummaries(showLoader: false),
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: primary),
              )
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(25),
                    children: [
                      const SizedBox(height: 100),
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 55,
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Center(
                        child: FilledButton.icon(
                          onPressed: _loadSummaries,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildStats(),
                      const SizedBox(height: 22),
                      const Text(
                        'All PDF Records',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF25213A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _search(),
                        decoration: InputDecoration(
                          hintText: 'Search PDF or student...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                            tooltip: 'Search',
                            onPressed: _search,
                            icon: const Icon(Icons.arrow_forward),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: InputDecoration(
                          labelText: 'Filter by status',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('All Status'),
                          ),
                          DropdownMenuItem(
                            value: 'completed',
                            child: Text('Completed'),
                          ),
                          DropdownMenuItem(
                            value: 'processing',
                            child: Text('Processing'),
                          ),
                          DropdownMenuItem(
                            value: 'failed',
                            child: Text('Failed'),
                          ),
                        ],
                        onChanged: _changeStatus,
                      ),
                      const SizedBox(height: 18),
                      if (_summaries.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 45),
                          child: Column(
                            children: [
                              Icon(
                                Icons.picture_as_pdf_outlined,
                                size: 55,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'No PDF summaries found.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._summaries.map(
                          (item) => _buildPdfCard(
                            Map<String, dynamic>.from(item),
                          ),
                        ),
                      _buildPagination(),
                    ],
                  ),
      ),
    );
  }
}