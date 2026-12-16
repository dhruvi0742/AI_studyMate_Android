
import 'package:flutter/material.dart';

import '../services/admin_study_planner_service.dart';

class AdminStudyTaskDetailScreen extends StatefulWidget {
  final String taskId;

  const AdminStudyTaskDetailScreen({
    super.key,
    required this.taskId,
  });

  @override
  State<AdminStudyTaskDetailScreen> createState() =>
      _AdminStudyTaskDetailScreenState();
}

class _AdminStudyTaskDetailScreenState
    extends State<AdminStudyTaskDetailScreen> {
  bool loading = true;
  String? error;
  Map<String, dynamic>? task;

  @override
  void initState() {
    super.initState();
    loadDetail();
  }

  Future<void> loadDetail() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result =
          await AdminStudyPlannerService.getTaskDetail(
        widget.taskId,
      );

      if (!mounted) return;

      setState(() {
        task = Map<String, dynamic>.from(result['task']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  String dateFormat(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'Not specified';
    }

    try {
      final date = DateTime.parse(value.toString());
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  Widget detailRow(
    String label,
    dynamic value,
    IconData icon,
  ) {
    final display = value == null || value.toString().isEmpty
        ? 'Not specified'
        : value.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF6C35DE)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  display,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget section(String title, List<Widget> children) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 22),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      appBar: AppBar(
        title: const Text('Study Task Details'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadDetail,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(error!),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadDetail,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : task == null
                  ? const Center(child: Text('Task not found.'))
                  : _buildContent(),
    );
  }

  Widget _buildContent() {
    final data = task!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        section('Student Information', [
          detailRow(
            'Student Name',
            data['studentName'],
            Icons.person,
          ),
          detailRow(
            'Email Address',
            data['studentEmail'],
            Icons.email_outlined,
          ),
          detailRow(
            'Student ID',
            data['userId'],
            Icons.badge_outlined,
          ),
        ]),

        section('Task Information', [
          detailRow(
            'Task Title',
            data['title'],
            Icons.task_alt,
          ),
          detailRow(
            'Subject',
            data['subject'],
            Icons.menu_book,
          ),
          detailRow(
            'Topic',
            data['topic'],
            Icons.topic,
          ),
          detailRow(
            'Notes',
            data['notes'],
            Icons.notes,
          ),
        ]),

        section('Schedule Information', [
          detailRow(
            'Study Date',
            dateFormat(data['date']),
            Icons.calendar_today,
          ),
          detailRow(
            'Start Time',
            data['startTime'],
            Icons.access_time,
          ),
          detailRow(
            'End Time',
            data['endTime'],
            Icons.timer_outlined,
          ),
          detailRow(
            'Scheduled Duration',
            '${data['scheduledMinutes'] ?? 0} minutes',
            Icons.hourglass_bottom,
          ),
          detailRow(
            'Exam Date',
            dateFormat(data['examDate']),
            Icons.school,
          ),
          detailRow(
            'Deadline',
            dateFormat(data['deadline']),
            Icons.event,
          ),
        ]),

        section('Task Status and Priority', [
          detailRow(
            'Status',
            data['status'],
            Icons.check_circle_outline,
          ),
          detailRow(
            'Priority',
            data['priority'],
            Icons.flag_outlined,
          ),
          detailRow(
            'Completed At',
            data['completedAt'] == null
                ? 'Not completed'
                : dateFormat(data['completedAt']),
            Icons.done_all,
          ),
        ]),

        section('Reminder Settings', [
          detailRow(
            'Reminder Enabled',
            data['reminderEnabled'] == true ? 'Yes' : 'No',
            Icons.notifications_active_outlined,
          ),
          detailRow(
            'Email Reminder',
            data['emailReminder'] == true ? 'Yes' : 'No',
            Icons.mark_email_read_outlined,
          ),
          detailRow(
            'Reminder Sent',
            data['reminderSent'] == true ? 'Yes' : 'No',
            Icons.send_outlined,
          ),
        ]),

        section('Record Information', [
          detailRow(
            'Created At',
            data['createdAt'],
            Icons.add_circle_outline,
          ),
          detailRow(
            'Last Updated',
            data['updatedAt'],
            Icons.update,
          ),
          detailRow(
            'Task ID',
            data['id'],
            Icons.fingerprint,
          ),
        ]),
      ],
    );
  }
}
