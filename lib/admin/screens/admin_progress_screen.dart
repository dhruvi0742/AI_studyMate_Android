
import 'package:flutter/material.dart';

import '../services/admin_progress_service.dart';

class AdminProgressScreen extends StatefulWidget {
  const AdminProgressScreen({super.key});

  @override
  State<AdminProgressScreen> createState() =>
      _AdminProgressScreenState();
}

class _AdminProgressScreenState extends State<AdminProgressScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  Map<String, dynamic> _data = {};

  bool _isLoading = true;
  bool _isSearching = false;

  String? _error;

  int _page = 1;
  final int _limit = 10;

  static const Color primary = Color(0xFF6C35DE);
  static const Color pageBackground = Color(0xFFF7F5FC);

  Map<String, dynamic> get _stats {
    final value = _data['stats'];

    return value is Map
        ? Map<String, dynamic>.from(value)
        : {};
  }

  List<Map<String, dynamic>> get _categories {
    final value = _data['categoryProgress'];

    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> get _distribution {
    final value = _data['performanceDistribution'];

    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> get _students {
    final value = _data['studentPerformance'];

    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic> get _pagination {
    final value = _data['pagination'];

    return value is Map
        ? Map<String, dynamic>.from(value)
        : {};
  }

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // LOAD PROGRESS DATA

  Future<void> _loadProgress({
    bool showLoader = true,
  }) async {
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final result =
          await AdminProgressService.getProgress(
        page: _page,
        limit: _limit,
        search: _searchController.text,
      );

      if (!mounted) return;

      setState(() {
        _data = result;
        _isLoading = false;
        _isSearching = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSearching = false;
        _error = e
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  // SEARCH

  void _search() {
    setState(() {
      _page = 1;
      _isSearching = true;
    });

    _loadProgress();
  }

  // PAGINATION

  void _changePage(int nextPage) {
    final pages = _number(
      _pagination['pages'],
      fallback: 1,
    );

    if (nextPage < 1 || nextPage > pages) return;

    setState(() {
      _page = nextPage;
    });

    _loadProgress();
  }

  // NUMBER CONVERSION

  int _number(
    dynamic value, {
    int fallback = 0,
  }) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        fallback;
  }

  double? _doubleOrNull(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString());
  }

  String _score(
    dynamic value, {
    String suffix = '%',
  }) {
    final number = _doubleOrNull(value);

    if (number == null) return 'N/A';

    return '${number.toStringAsFixed(1)}$suffix';
  }

  // DATE FORMAT

  String _date(dynamic value) {
    if (value == null) {
      return 'No activity recorded';
    }

    final parsed = DateTime.tryParse(
      value.toString(),
    );

    if (parsed == null) {
      return 'No activity recorded';
    }

    final local = parsed.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  // CONVERT camelCase TO READABLE LABEL
  // No RegExp replaceAllMapped callback is used here.

  String _humanizeKey(String key) {
    if (key.isEmpty) return key;

    final buffer = StringBuffer();

    for (int i = 0; i < key.length; i++) {
      final character = key[i];
      final code = character.codeUnitAt(0);

      final isUppercase =
          code >= 65 && code <= 90;

      if (isUppercase && i > 0) {
        buffer.write(' ');
      }

      buffer.write(character.toLowerCase());
    }

    final result = buffer.toString();

    return result[0].toUpperCase() +
        result.substring(1);
  }

  // MAIN UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        title: const Text(
          'Progress Reports',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF241B35),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _loadProgress(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading && _data.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                color: primary,
              ),
            )
          : _error != null && _data.isEmpty
              ? _errorView()
              : RefreshIndicator(
                  color: primary,
                  onRefresh: () => _loadProgress(
                    showLoader: false,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildHeader(),

                      const SizedBox(height: 18),

                      _buildStats(),

                      const SizedBox(height: 22),

                      _sectionTitle(
                        'Category Performance',
                      ),

                      const SizedBox(height: 10),

                      _buildCategories(),

                      const SizedBox(height: 22),

                      _sectionTitle(
                        'Performance Distribution',
                      ),

                      const SizedBox(height: 10),

                      _buildDistribution(),

                      const SizedBox(height: 22),

                      _sectionTitle(
                        'Student Performance',
                      ),

                      const SizedBox(height: 10),

                      _buildSearch(),

                      const SizedBox(height: 12),

                      if (_error != null)
                        _inlineError(),

                      _buildStudents(),

                      const SizedBox(height: 14),

                      _buildPagination(),

                      const SizedBox(height: 24),

                      _buildDefinitions(),
                    ],
                  ),
                ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF7047EB),
            Color(0xFF5125B8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Student Learning Overview',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Monitor student activity, quiz results and overall learning performance.',
            style: TextStyle(
              color: Colors.white70,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // STATISTICS

  Widget _buildStats() {
    final items = [
      _StatItem(
        'Total Students',
        _stats['totalStudents'] ?? 0,
        Icons.people_alt_outlined,
        const Color(0xFF7047EB),
      ),
      _StatItem(
        'Active Learners',
        _stats['activeLearners'] ?? 0,
        Icons.auto_graph_rounded,
        const Color(0xFF159B76),
      ),
      _StatItem(
        'Average Test Score',
        _score(_stats['averageTestScore']),
        Icons.analytics_outlined,
        const Color(0xFF2878D0),
      ),
      _StatItem(
        'Completed Tests',
        _stats['completedTests'] ?? 0,
        Icons.task_alt_rounded,
        const Color(0xFF159B76),
      ),
      _StatItem(
        'Test Attempts',
        _stats['testAttempts'] ?? 0,
        Icons.assignment_outlined,
        const Color(0xFFDB8A25),
      ),
      _StatItem(
        'High Performers',
        _stats['highPerformers'] ?? 0,
        Icons.emoji_events_outlined,
        const Color(0xFFB17A16),
      ),
      _StatItem(
        'Completed Interviews',
        _stats['completedInterviews'] ?? 0,
        Icons.record_voice_over_outlined,
        const Color(0xFF8A55C5),
      ),
      _StatItem(
        'Resume Analyses',
        _stats['resumeAnalyses'] ?? 0,
        Icons.description_outlined,
        const Color(0xFF2878D0),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 560
                    ? 3
                    : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics:
              const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio:
                constraints.maxWidth < 380
                    ? 1.25
                    : 1.45,
          ),
          itemBuilder: (context, index) {
            return _statCard(items[index]);
          },
        );
      },
    );
  }

  Widget _statCard(_StatItem item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFECE7F5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: item.color.withValues(
                alpha: 0.10,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              item.icon,
              color: item.color,
              size: 20,
            ),
          ),
          Text(
            item.value.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF29213A),
            ),
          ),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  // SECTION TITLE

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Color(0xFF29213A),
      ),
    );
  }

  // CATEGORY PERFORMANCE

  Widget _buildCategories() {
    if (_categories.isEmpty) {
      return _emptyCard(
        'No category performance data available.',
      );
    }

    return Column(
      children: _categories.map((category) {
        final label =
            category['label']?.toString() ??
                'Category';

        final metric =
            category['metric']?.toString() ??
                'percentage';

        final value =
            _doubleOrNull(category['value']);

        final attempts =
            _number(category['attempts']);

        final completed =
            _number(category['completed']);

        final scored =
            _number(category['scoredAttempts']);

        final String displayValue;

        if (value == null) {
          displayValue = metric == 'count'
              ? '$completed analyses'
              : 'No score yet';
        } else if (metric == 'rating') {
          displayValue =
              '${value.toStringAsFixed(1)} / 10';
        } else {
          displayValue = _score(value);
        }

        final progress = value == null
            ? 0.0
            : metric == 'rating'
                ? (value / 10).clamp(0.0, 1.0)
                : (value / 100).clamp(0.0, 1.0);

        return Container(
          margin: const EdgeInsets.only(
            bottom: 10,
          ),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFFECE7F5),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Text(
                    displayValue,
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor:
                      const Color(0xFFEDE8F6),
                  color: primary,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Attempts: $attempts   •   Completed: $completed   •   Scored: $scored',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // PERFORMANCE DISTRIBUTION

  Widget _buildDistribution() {
    if (_distribution.isEmpty) {
      return _emptyCard(
        'No performance distribution available.',
      );
    }

    final total = _distribution.fold<int>(
      0,
      (sum, item) {
        return sum + _number(item['count']);
      },
    );

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        children: _distribution.map((item) {
          final count = _number(item['count']);

          final ratio = total == 0
              ? 0.0
              : count / total;

          return Padding(
            padding: const EdgeInsets.only(
              bottom: 15,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item['label']?.toString() ??
                            '',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '$count students',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius:
                      BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 9,
                    backgroundColor:
                        const Color(0xFFEDE8F6),
                    color: _bandColor(
                      item['key']?.toString() ?? '',
                    ),
                  ),
                ),
                if ((item['description'] ?? '')
                    .toString()
                    .isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    item['description'].toString(),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _bandColor(String key) {
    switch (key) {
      case 'excellent':
        return const Color(0xFF159B76);

      case 'good':
        return const Color(0xFF2878D0);

      case 'average':
        return const Color(0xFFDB8A25);

      default:
        return const Color(0xFFD65A5A);
    }
  }

  // SEARCH

  Widget _buildSearch() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText:
                  'Search student name or email',
              prefixIcon:
                  const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFECE7F5),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFECE7F5),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed:
                _isSearching ? null : _search,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(12),
              ),
            ),
            child: _isSearching
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Search'),
          ),
        ),
      ],
    );
  }

  // STUDENT PERFORMANCE

  Widget _buildStudents() {
    if (_students.isEmpty) {
      return _emptyCard(
        _searchController.text.trim().isEmpty
            ? 'No students have completed scored tests yet.'
            : 'No students found for this search.',
      );
    }

    return Column(
      children: _students.map((student) {
        final name =
            student['name']?.toString() ??
                'Student';

        final email =
            student['email']?.toString() ?? '';

        final average =
            _doubleOrNull(student['average']) ??
                0;

        final performance =
            student['performance']?.toString() ??
                'Needs Attention';

        final photo =
            student['photoURL']?.toString() ?? '';

        return Container(
          margin: const EdgeInsets.only(
            bottom: 10,
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFFECE7F5),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor:
                        primary.withValues(
                      alpha: 0.10,
                    ),
                    backgroundImage:
                        photo.isNotEmpty
                            ? NetworkImage(photo)
                            : null,
                    child: photo.isEmpty
                        ? Text(
                            name.isNotEmpty
                                ? name[0].toUpperCase()
                                : 'S',
                            style: const TextStyle(
                              color: primary,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          email,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _performanceBadge(performance),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _studentMetric(
                    'Tests',
                    '${_number(student['tests'])}',
                  ),
                  _studentMetric(
                    'Passed',
                    '${_number(student['passed'])}',
                  ),
                  _studentMetric(
                    'Average',
                    _score(student['average']),
                  ),
                  _studentMetric(
                    'Highest',
                    _score(student['highest']),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius:
                    BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value:
                      (average / 100).clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor:
                      const Color(0xFFEDE8F6),
                  color:
                      _bandColorForPerformance(
                    performance,
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: Colors.black45,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Last activity: ${_date(student['lastActivity'])}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  Text(
                    '${_number(student['tests'])} tests',
                    style: const TextStyle(
                      fontSize: 11,
                      color: primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _studentMetric(
    String label,
    String value,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  // PERFORMANCE BADGE

  Widget _performanceBadge(String performance) {
    final color =
        _bandColorForPerformance(performance);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        performance,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Color _bandColorForPerformance(
    String performance,
  ) {
    switch (performance) {
      case 'Excellent':
        return const Color(0xFF159B76);

      case 'Good':
        return const Color(0xFF2878D0);

      case 'Average':
        return const Color(0xFFDB8A25);

      default:
        return const Color(0xFFD65A5A);
    }
  }

  // PAGINATION

  Widget _buildPagination() {
    final current = _number(
      _pagination['page'],
      fallback: _page,
    );

    final pages = _number(
      _pagination['pages'],
      fallback: 1,
    );

    final total =
        _number(_pagination['total']);

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Page $current of $pages  •  $total students',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Previous page',
            onPressed: current > 1
                ? () => _changePage(current - 1)
                : null,
            icon: const Icon(
              Icons.chevron_left_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: current < pages
                ? () => _changePage(current + 1)
                : null,
            icon: const Icon(
              Icons.chevron_right_rounded,
            ),
          ),
        ],
      ),
    );
  }

  // DEFINITIONS

  Widget _buildDefinitions() {
    final definitions = _data['definitions'];

    if (definitions is! Map ||
        definitions.isEmpty) {
      return const SizedBox.shrink();
    }

    return ExpansionTile(
      tilePadding:
          const EdgeInsets.symmetric(horizontal: 4),
      title: const Text(
        'How performance is calculated',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      children: definitions.entries.map((entry) {
        final label = _humanizeKey(
          entry.key.toString(),
        );

        return ListTile(
          dense: true,
          title: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          subtitle: Text(
            entry.value.toString(),
            style: const TextStyle(fontSize: 11),
          ),
        );
      }).toList(),
    );
  }

  // ERROR MESSAGE

  Widget _inlineError() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        _error!,
        style: const TextStyle(
          color: Colors.red,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to load progress reports',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _loadProgress(),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // EMPTY STATE

  Widget _emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.black54,
        ),
      ),
    );
  }

  // COMMON CARD DECORATION

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
        color: const Color(0xFFECE7F5),
      ),
    );
  }
}

// STATISTICS MODEL

class _StatItem {
  final String title;
  final Object value;
  final IconData icon;
  final Color color;

  const _StatItem(
    this.title,
    this.value,
    this.icon,
    this.color,
  );
}
