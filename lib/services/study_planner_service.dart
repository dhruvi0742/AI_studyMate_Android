
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class StudyPlannerService {
  // Common API URL for Chrome and Android
  static String get baseUrl => ApiConfig.baseUrl;

  static const Duration timeout = Duration(seconds: 30);

  static String get endpoint => '$baseUrl/api/study-planner';

  // Firebase authentication headers
  Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login to continue.');
    }

    final idToken = await user.getIdToken();

    if (idToken == null || idToken.isEmpty) {
      throw Exception('Unable to get Firebase authentication token.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  // Handle API response
  Map<String, dynamic> _handleResponse(
    http.Response response,
  ) {
    Map<String, dynamic> data;

    try {
      data = Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    } catch (_) {
      throw Exception(
        'Invalid server response. Status: ${response.statusCode}',
      );
    }

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['success'] == true) {
      return data;
    }

    throw Exception(
      data['message'] ?? 'Something went wrong.',
    );
  }

  // GET: Load all study tasks
  Future<List<Map<String, dynamic>>> getTasks() async {
    final response = await http
        .get(
          Uri.parse(endpoint),
          headers: await _headers(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);

    final List<dynamic> tasks = data['tasks'] ?? [];

    return tasks
        .map(
          (item) => Map<String, dynamic>.from(item),
        )
        .toList();
  }

  // POST: Create a new task
  Future<Map<String, dynamic>> createTask({
    required String title,
    required String subject,
    String topic = '',
    required String date,
    required String startTime,
    required String endTime,
    String priority = 'Medium',
    String notes = '',
    String examDate = '',
    String deadline = '',
    bool reminderEnabled = true,
    bool emailReminder = true,
  }) async {
    final body = {
      'title': title,
      'subject': subject,
      'topic': topic,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'priority': priority,
      'notes': notes,
      'examDate': examDate,
      'deadline': deadline,
      'reminderEnabled': reminderEnabled,
      'emailReminder': emailReminder,
    };

    final response = await http
        .post(
          Uri.parse(endpoint),
          headers: await _headers(),
          body: jsonEncode(body),
        )
        .timeout(timeout);

    return _handleResponse(response)['task'];
  }

  // PUT: Update an existing task
  Future<Map<String, dynamic>> updateTask({
    required String id,
    required String title,
    required String subject,
    String topic = '',
    required String date,
    required String startTime,
    required String endTime,
    String priority = 'Medium',
    String notes = '',
    String examDate = '',
    String deadline = '',
    bool reminderEnabled = true,
    bool emailReminder = true,
  }) async {
    final body = {
      'title': title,
      'subject': subject,
      'topic': topic,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'priority': priority,
      'notes': notes,
      'examDate': examDate,
      'deadline': deadline,
      'reminderEnabled': reminderEnabled,
      'emailReminder': emailReminder,
    };

    final response = await http
        .put(
          Uri.parse('$endpoint/$id'),
          headers: await _headers(),
          body: jsonEncode(body),
        )
        .timeout(timeout);

    return _handleResponse(response)['task'];
  }

  // PATCH: Mark task as completed
  Future<Map<String, dynamic>> completeTask(String id) async {
    final response = await http
        .patch(
          Uri.parse('$endpoint/$id/complete'),
          headers: await _headers(),
        )
        .timeout(timeout);

    return _handleResponse(response)['task'];
  }

  // PATCH: Reschedule a task
  Future<Map<String, dynamic>> rescheduleTask({
    required String id,
    required String date,
  }) async {
    final response = await http
        .patch(
          Uri.parse('$endpoint/$id/reschedule'),
          headers: await _headers(),
          body: jsonEncode({
            'date': date,
          }),
        )
        .timeout(timeout);

    return _handleResponse(response)['task'];
  }

  // DELETE: Remove a task
  Future<void> deleteTask(String id) async {
    final response = await http
        .delete(
          Uri.parse('$endpoint/$id'),
          headers: await _headers(),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  // GET: Study statistics
  Future<Map<String, dynamic>> getStats() async {
    final response = await http
        .get(
          Uri.parse('$endpoint/stats'),
          headers: await _headers(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);

    return Map<String, dynamic>.from(
      data['stats'] ?? {},
    );
  }
}
