
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/study_planner_service.dart';

class StudyTask {
  final String id;
  final String title;
  final String subject;
  final String topic;
  final DateTime dueDate;
  final String startTime;
  final String endTime;
  final String status;
  final String priority;
  final String notes;
  final bool reminderEnabled;
  final bool emailReminder;

  const StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.topic,
    required this.dueDate,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.priority,
    required this.notes,
    required this.reminderEnabled,
    required this.emailReminder,
  });

  bool get isCompleted => status == 'Completed';
  bool get isMissed => status == 'Missed';

  factory StudyTask.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['date'] ?? '').toString();

    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(rawDate);
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return StudyTask(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subject: (json['subject'] ?? '').toString(),
      topic: (json['topic'] ?? '').toString(),
      dueDate: parsedDate,
      startTime: (json['startTime'] ?? '09:00').toString(),
      endTime: (json['endTime'] ?? '10:00').toString(),
      status: (json['status'] ?? 'Pending').toString(),
      priority: (json['priority'] ?? 'Medium').toString(),
      notes: (json['notes'] ?? '').toString(),
      reminderEnabled: json['reminderEnabled'] == true,
      emailReminder: json['emailReminder'] == true,
    );
  }
}

class StudyPlannerScreen extends StatefulWidget {
  const StudyPlannerScreen({super.key});

  @override
  State<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends State<StudyPlannerScreen> {
  final Color primaryColor = const Color(0xFF6C35DE);
  final Color backgroundColor = const Color(0xFFF7F5FC);

  final StudyPlannerService plannerService = StudyPlannerService();

  final List<StudyTask> tasks = [];
  final TextEditingController searchController = TextEditingController();

  String selectedFilter = 'All';
  String searchQuery = '';
  bool isLoading = true;
  bool isSaving = false;

  int get completedTasks =>
      tasks.where((task) => task.isCompleted).length;

  int get pendingTasks =>
      tasks.where((task) => task.status == 'Pending').length;

  int get missedTasks =>
      tasks.where((task) => task.isMissed).length;

  int get todayTasks => tasks.where((task) {
        return DateUtils.isSameDay(task.dueDate, DateTime.now());
      }).length;

  double get progress =>
      tasks.isEmpty ? 0 : completedTasks / tasks.length;

  List<StudyTask> get filteredTasks {
    List<StudyTask> result = List.from(tasks);

    switch (selectedFilter) {
      case 'Today':
        result = result
            .where((task) =>
                DateUtils.isSameDay(task.dueDate, DateTime.now()))
            .toList();
        break;
      case 'Pending':
        result = result
            .where((task) => task.status == 'Pending')
            .toList();
        break;
      case 'Completed':
        result = result.where((task) => task.isCompleted).toList();
        break;
      case 'Missed':
        result = result.where((task) => task.isMissed).toList();
        break;
    }

    if (searchQuery.isNotEmpty) {
      result = result.where((task) {
        return task.title.toLowerCase().contains(searchQuery) ||
            task.subject.toLowerCase().contains(searchQuery) ||
            task.topic.toLowerCase().contains(searchQuery);
      }).toList();
    }

    result.sort((a, b) {
      final first = DateTime(
        a.dueDate.year,
        a.dueDate.month,
        a.dueDate.day,
        int.tryParse(a.startTime.split(':').first) ?? 0,
        int.tryParse(a.startTime.split(':').last) ?? 0,
      );
      final second = DateTime(
        b.dueDate.year,
        b.dueDate.month,
        b.dueDate.day,
        int.tryParse(b.startTime.split(':').first) ?? 0,
        int.tryParse(b.startTime.split(':').last) ?? 0,
      );
      return first.compareTo(second);
    });

    return result;
  }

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

  Future<void> loadTasks() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final result = await plannerService.getTasks();

      if (!mounted) return;

      setState(() {
        tasks
          ..clear()
          ..addAll(result.map(StudyTask.fromJson));
      });
    } catch (e) {
      if (mounted) {
        showMessage('Could not load study tasks: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  int timeToMinutes(String time) {
    final parts = time.split(':');
    return (int.tryParse(parts[0]) ?? 0) * 60 +
        (int.tryParse(parts[1]) ?? 0);
  }

  Future<void> saveTask({
    StudyTask? existingTask,
    required String title,
    required String subject,
    required String topic,
    required DateTime date,
    required TimeOfDay start,
    required TimeOfDay end,
    required String priority,
    required String notes,
    required bool reminderEnabled,
    required bool emailReminder,
  }) async {
    if (timeToMinutes(formatTime(end)) <=
        timeToMinutes(formatTime(start))) {
      showMessage('End time must be later than start time.',
          isError: true);
      return;
    }

    setState(() => isSaving = true);

    try {
      final dateString = DateFormat('yyyy-MM-dd').format(date);

      if (existingTask == null) {
        await plannerService.createTask(
          title: title,
          subject: subject,
          topic: topic,
          date: dateString,
          startTime: formatTime(start),
          endTime: formatTime(end),
          priority: priority,
          notes: notes,
          reminderEnabled: reminderEnabled,
          emailReminder: emailReminder,
        );

        showMessage('Study task added successfully!');
      } else {
        await plannerService.updateTask(
          id: existingTask.id,
          title: title,
          subject: subject,
          topic: topic,
          date: dateString,
          startTime: formatTime(start),
          endTime: formatTime(end),
          priority: priority,
          notes: notes,
          reminderEnabled: reminderEnabled,
          emailReminder: emailReminder,
        );

        showMessage('Study task updated successfully!');
      }

      await loadTasks();
    } catch (e) {
      showMessage('Unable to save task: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> completeTask(StudyTask task) async {
    if (task.isCompleted) return;

    try {
      await plannerService.completeTask(task.id);
      showMessage('Task marked as completed!');
      await loadTasks();
    } catch (e) {
      showMessage('Could not complete task: $e', isError: true);
    }
  }

  Future<void> deleteTask(StudyTask task) async {
    try {
      await plannerService.deleteTask(task.id);
      showMessage('Task deleted successfully!');
      await loadTasks();
    } catch (e) {
      showMessage('Could not delete task: $e', isError: true);
    }
  }

  Future<void> showTaskDialog({StudyTask? task}) async {
    final isEditing = task != null;

    final titleController =
        TextEditingController(text: task?.title ?? '');
    final subjectController =
        TextEditingController(text: task?.subject ?? '');
    final topicController =
        TextEditingController(text: task?.topic ?? '');
    final notesController =
        TextEditingController(text: task?.notes ?? '');

    DateTime selectedDate = task?.dueDate ?? DateTime.now();

    TimeOfDay selectedStart = TimeOfDay(
      hour: int.tryParse(task?.startTime.split(':').first ?? '') ?? 9,
      minute: int.tryParse(task?.startTime.split(':').last ?? '') ?? 0,
    );

    TimeOfDay selectedEnd = TimeOfDay(
      hour: int.tryParse(task?.endTime.split(':').first ?? '') ?? 10,
      minute: int.tryParse(task?.endTime.split(':').last ?? '') ?? 0,
    );

    String selectedPriority = task?.priority ?? 'Medium';
    bool reminderEnabled = task?.reminderEnabled ?? true;
    bool emailReminder = task?.emailReminder ?? true;

    await showDialog(
      context: context,
      barrierDismissible: !isSaving,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                isEditing ? 'Edit Study Task' : 'Add Study Task',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _dialogField(
                        controller: titleController,
                        label: 'Task Title',
                        hint: 'Complete Flutter Unit 1',
                        icon: Icons.task_alt,
                      ),
                      const SizedBox(height: 13),
                      _dialogField(
                        controller: subjectController,
                        label: 'Subject',
                        hint: 'Flutter',
                        icon: Icons.book_outlined,
                      ),
                      const SizedBox(height: 13),
                      _dialogField(
                        controller: topicController,
                        label: 'Topic (Optional)',
                        hint: 'State Management',
                        icon: Icons.topic_outlined,
                      ),
                      const SizedBox(height: 13),
                      DropdownButtonFormField<String>(
                        initialValue: selectedPriority,
                        decoration: _inputDecoration(
                          'Priority',
                          Icons.flag_outlined,
                        ),
                        items: ['High', 'Medium', 'Low']
                            .map((value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            updateDialog(
                                () => selectedPriority = value);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.calendar_month,
                            color: primaryColor),
                        title: const Text('Study Date'),
                        subtitle: Text(
                          DateFormat('dd MMM yyyy')
                              .format(selectedDate),
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: dialogContext,
                              initialDate: selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              updateDialog(
                                  () => selectedDate = picked);
                            }
                          },
                          child: const Text('Change'),
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.access_time,
                            color: primaryColor),
                        title: const Text('Start Time'),
                        subtitle: Text(selectedStart.format(context)),
                        trailing: TextButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: dialogContext,
                              initialTime: selectedStart,
                            );
                            if (picked != null) {
                              updateDialog(
                                  () => selectedStart = picked);
                            }
                          },
                          child: const Text('Change'),
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.schedule,
                            color: primaryColor),
                        title: const Text('End Time'),
                        subtitle: Text(selectedEnd.format(context)),
                        trailing: TextButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: dialogContext,
                              initialTime: selectedEnd,
                            );
                            if (picked != null) {
                              updateDialog(() => selectedEnd = picked);
                            }
                          },
                          child: const Text('Change'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _dialogField(
                        controller: notesController,
                        label: 'Notes (Optional)',
                        hint: 'Additional study details...',
                        icon: Icons.notes_outlined,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: primaryColor,
                        title: const Text('Enable Reminder'),
                        subtitle:
                            const Text('Enable task reminder'),
                        value: reminderEnabled,
                        onChanged: (value) {
                          updateDialog(
                              () => reminderEnabled = value);
                          if (!value) {
                            updateDialog(() => emailReminder = false);
                          }
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: primaryColor,
                        title: const Text('Email Reminder'),
                        subtitle: const Text(
                            'Receive an email with a completion link'),
                        value: emailReminder,
                        onChanged: reminderEnabled
                            ? (value) {
                                updateDialog(
                                    () => emailReminder = value);
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final subject =
                              subjectController.text.trim();

                          if (title.isEmpty || subject.isEmpty) {
                            showMessage(
                              'Please enter task title and subject.',
                              isError: true,
                            );
                            return;
                          }

                          await saveTask(
                            existingTask: task,
                            title: title,
                            subject: subject,
                            topic: topicController.text.trim(),
                            date: selectedDate,
                            start: selectedStart,
                            end: selectedEnd,
                            priority: selectedPriority,
                            notes: notesController.text.trim(),
                            reminderEnabled: reminderEnabled,
                            emailReminder: emailReminder,
                          );

                          if (mounted && dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isEditing ? 'Update Task' : 'Add Task'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    subjectController.dispose();
    topicController.dispose();
    notesController.dispose();
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: _inputDecoration(label, icon).copyWith(
        hintText: hint,
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Future<void> confirmDelete(StudyTask task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Task?'),
          content: Text(
              'Are you sure you want to delete "${task.title}"?'),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await deleteTask(task);
    }
  }

  Color getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  Color getStatusColor(StudyTask task) {
    if (task.isCompleted) return Colors.green;
    if (task.isMissed) return Colors.red;
    return Colors.orange;
  }

  Widget statCard(
    String title,
    int count,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 10),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget taskCard(StudyTask task) {
    final priorityColor = getPriorityColor(task.priority);
    final statusColor = getStatusColor(task);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Checkbox(
            value: task.isCompleted,
            activeColor: primaryColor,
            onChanged: task.isCompleted || task.isMissed
                ? null
                : (_) => completeTask(task),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    color: task.isCompleted
                        ? Colors.grey
                        : Colors.black87,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  task.subject,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                if (task.topic.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Topic: ${task.topic}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _infoLabel(
                      Icons.calendar_today,
                      DateFormat('dd MMM yyyy').format(task.dueDate),
                    ),
                    _infoLabel(
                      Icons.access_time,
                      '${task.startTime} - ${task.endTime}',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  children: [
                    _tag(
                      '${task.priority} Priority',
                      priorityColor,
                    ),
                    _tag(task.status, statusColor),
                    if (task.emailReminder)
                      _tag('Email Reminder', primaryColor),
                  ],
                ),
                if (task.notes.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    task.notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: task.isCompleted
                    ? null
                    : () => showTaskDialog(task: task),
                icon: Icon(
                  Icons.edit_outlined,
                  color: task.isCompleted
                      ? Colors.grey
                      : primaryColor,
                  size: 20,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => confirmDelete(task),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoLabel(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleTasks = filteredTasks;

    if (isLoading) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: primaryColor),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryColor,
          onRefresh: loadTasks,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Manage Your Study Time 📚',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Plan your tasks and achieve your learning goals.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 22),

                Row(
                  children: [
                    statCard('Total', tasks.length,
                        Icons.assignment_outlined, Colors.blue),
                    const SizedBox(width: 9),
                    statCard('Pending', pendingTasks,
                        Icons.pending_actions, Colors.orange),
                    const SizedBox(width: 9),
                    statCard('Completed', completedTasks,
                        Icons.check_circle_outline, Colors.green),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    statCard('Today', todayTasks,
                        Icons.today_outlined, primaryColor),
                    const SizedBox(width: 9),
                    statCard('Missed', missedTasks,
                        Icons.event_busy_outlined, Colors.red),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.trending_up,
                                color: primaryColor),
                            const SizedBox(height: 10),
                            Text(
                              '${(progress * 100).toInt()}%',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Progress',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Study Progress',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text('$completedTasks / ${tasks.length} completed'),
                          Text(
                            '${(progress * 100).toInt()}%',
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 9,
                          color: primaryColor,
                          backgroundColor: Colors.grey.shade200,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'My Study Tasks',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => showTaskDialog(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Task'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search tasks, subjects or topics...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              searchController.clear();
                              setState(() => searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'All',
                      'Today',
                      'Pending',
                      'Completed',
                      'Missed',
                    ].map((filter) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: selectedFilter == filter,
                          selectedColor: primaryColor,
                          labelStyle: TextStyle(
                            color: selectedFilter == filter
                                ? Colors.white
                                : Colors.black87,
                          ),
                          onSelected: (_) {
                            setState(() => selectedFilter = filter);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 15),

                if (visibleTasks.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 50,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No tasks found',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Add a study task to get started.',
                          style: TextStyle(
                              color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  )
                else
                  ...visibleTasks.map(taskCard),

                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
