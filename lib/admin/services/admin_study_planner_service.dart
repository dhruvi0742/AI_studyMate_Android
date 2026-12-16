
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class AdminStudyPlannerService {
  static Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login again.');
    }

    final token = await user.getIdToken();

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decode(http.Response response) {
    final data = jsonDecode(response.body);

    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid server response.');
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Something went wrong.',
      );
    }

    return data;
  }

  static Future<Map<String, dynamic>> getStudyPlanner({
    int page = 1,
    int limit = 6,
    String search = '',
    String status = 'all',
    String priority = 'all',
  }) async {
    final headers = await _headers();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/study-planner',
    ).replace(
      queryParameters: {
        'page': page.toString(),
        'limit': limit.toString(),
        'search': search,
        'status': status,
        'priority': priority,
      },
    );

    final response = await http.get(uri, headers: headers);

    return _decode(response);
  }

  static Future<Map<String, dynamic>> getTaskDetail(
    String taskId,
  ) async {
    final headers = await _headers();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/study-planner/$taskId',
    );

    final response = await http.get(uri, headers: headers);

    return _decode(response);
  }
}
