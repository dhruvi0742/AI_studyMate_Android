
import 'package:flutter/material.dart';

import '../services/admin_study_planner_service.dart';
import 'admin_study_task_detail_screen.dart';

class AdminStudyPlannerScreen extends StatefulWidget {
  const AdminStudyPlannerScreen({super.key});

  @override
  State<AdminStudyPlannerScreen> createState() =>
      _AdminStudyPlannerScreenState();
}

class _AdminStudyPlannerScreenState
    extends State<AdminStudyPlannerScreen> {
  final Color primary = const Color(0xFF6C35DE);

  final TextEditingController searchController =
      TextEditingController();

  bool loading = true;
  String? error;

  List<dynamic> tasks = [];
  List<dynamic> subjects = [];

  Map<String, dynamic> stats = {};
  Map<String, dynamic> pagination = {};

  int page = 1;
  final int limit = 6;

  String status = 'all';
  String priority = 'all';

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadTasks({int? newPage}) async {
    if (newPage != null) page = newPage;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result =
          await AdminStudyPlannerService.getStudyPlanner(
        page: page,
        limit: limit,
        search: searchController.text.trim(),
        status: status,
        priority: priority,
      );

      if (!mounted) return;

      setState(() {
        tasks = result['tasks'] ?? [];
        subjects = result['subjects'] ?? [];
        stats = result['stats'] ?? {};
        pagination = result['pagination'] ?? {};
        page = (pagination['page'] as num?)?.toInt() ?? page;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String number(dynamic value) {
    return (value as num?)?.toString() ?? '0';
  }

  String minutes(dynamic value) {
    final total = (value as num?)?.toInt() ?? 0;
    final hours = total ~/ 60;
    final mins = total % 60;

    if (hours == 0) return '$mins min';
    if (mins == 0) return '$hours hr';

    return '$hours hr $mins min';
  }

  Color statusColor(String value) {
    switch (value) {
      case 'Completed':
        return Colors.green;
      case 'Missed':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Color priorityColor(String value) {
    switch (value) {
      case 'High':
        return Colors.red;
      case 'Low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  String dateFormat(dynamic value) {
    if (value == null || value.toString().isEmpty) return 'No date';

    try {
      final date = DateTime.parse(value.toString());
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  Widget statCard(String title, dynamic value, IconData icon,
      Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 10),
          Text(
            number(value),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildStats() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.65,
      children: [
        statCard('Total Tasks', stats['totalTasks'],
            Icons.task_alt, primary),
        statCard('Pending', stats['pendingTasks'],
            Icons.pending_actions, Colors.orange),
        statCard('Completed', stats['completedTasks'],
            Icons.check_circle_outline, Colors.green),
        statCard('Missed', stats['missedTasks'],
            Icons.event_busy, Colors.red),
        statCard('Overdue', stats['overduePendingTasks'],
            Icons.warning_amber, Colors.red),
        statCard('Upcoming', stats['upcomingTasks'],
            Icons.upcoming, Colors.blue),
      ],
    );
  }

  Widget buildFilters() {
    return Column(
      children: [
        TextField(
          controller: searchController,
          onSubmitted: (_) => loadTasks(newPage: 1),
          decoration: InputDecoration(
            hintText: 'Search student, title, subject...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              onPressed: () {
                searchController.clear();
                loadTasks(newPage: 1);
              },
              icon: const Icon(Icons.clear),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(
                      value: 'Pending', child: Text('Pending')),
                  DropdownMenuItem(
                      value: 'Completed', child: Text('Completed')),
                  DropdownMenuItem(
                      value: 'Missed', child: Text('Missed')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  status = value;
                  loadTasks(newPage: 1);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: priority,
                decoration: const InputDecoration(
                  labelText: 'Priority',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(
                      value: 'High', child: Text('High')),
                  DropdownMenuItem(
                      value: 'Medium', child: Text('Medium')),
                  DropdownMenuItem(
                      value: 'Low', child: Text('Low')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  priority = value;
                  loadTasks(newPage: 1);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget taskCard(Map<String, dynamic> task) {
    final taskStatus = task['status']?.toString() ?? 'Pending';
    final taskPriority = task['priority']?.toString() ?? 'Medium';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => AdminStudyTaskDetailScreen(
                taskId: task['id'].toString(),
              ),
            ),
          );

          if (changed == true) loadTasks();
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: primary.withValues(alpha: 0.10),
                    child: Icon(Icons.person, color: primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task['studentName'] ?? 'Unknown Student',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          task['studentEmail'] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios,
                      size: 15, color: Colors.grey.shade500),
                ],
              ),
              const Divider(height: 24),
              Text(
                task['title'] ?? 'Untitled Task',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${task['subject'] ?? 'Uncategorized'}'
                '${(task['topic'] ?? '').toString().isNotEmpty ? ' • ${task['topic']}' : ''}',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(taskStatus, statusColor(taskStatus)),
                  _chip(taskPriority, priorityColor(taskPriority)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 15),
                  const SizedBox(width: 5),
                  Text(dateFormat(task['date'])),
                  const Spacer(),
                  const Icon(Icons.access_time, size: 15),
                  const SizedBox(width: 5),
                  Text(
                    '${task['startTime'] ?? ''} - ${task['endTime'] ?? ''}',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Scheduled: ${minutes(task['scheduledMinutes'])}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget buildPagination() {
    final pages = (pagination['pages'] as num?)?.toInt() ?? 1;
    final total = (pagination['total'] as num?)?.toInt() ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: page > 1 && !loading
                ? () => loadTasks(newPage: page - 1)
                : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            'Page $page of $pages  •  $total tasks',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          IconButton(
            onPressed: page < pages && !loading
                ? () => loadTasks(newPage: page + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text(
          'Study Planner Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => loadTasks(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadTasks,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Study Planner Overview',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            if (loading && tasks.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(35),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (error != null && tasks.isEmpty)
              _errorWidget()
            else ...[
              buildStats(),
              const SizedBox(height: 20),

              Text(
                'Completion Rate: ${number(stats['completionRate'])}%',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: ((stats['completionRate'] as num?)?.toDouble() ?? 0) / 100,
                minHeight: 8,
                borderRadius: BorderRadius.circular(10),
                color: primary,
                backgroundColor: Colors.grey.shade300,
              ),

              const SizedBox(height: 20),
              const Text(
                'Study Tasks',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              buildFilters(),
              const SizedBox(height: 16),

              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (error != null)
                _errorWidget()
              else if (tasks.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Text('No study tasks found.'),
                  ),
                )
              else
                ...tasks.map(
                  (task) => taskCard(
                    Map<String, dynamic>.from(task),
                  ),
                ),

              if (tasks.isNotEmpty) buildPagination(),

              if (subjects.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Subject Overview',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...subjects.map((item) {
                  final subject =
                      Map<String, dynamic>.from(item);
                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(subject['subject'] ?? ''),
                      subtitle: Text(
                        '${subject['completedTasks']} completed'
                        ' / ${subject['totalTasks']} total',
                      ),
                      trailing: Text(
                        '${subject['completionRate']}%',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _errorWidget() {
    return Column(
      children: [
        const Icon(Icons.error_outline, color: Colors.red, size: 40),
        const SizedBox(height: 10),
        Text(error ?? 'Something went wrong.'),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: () => loadTasks(),
          child: const Text('Retry'),
        ),
      ],
    );
  }
}
