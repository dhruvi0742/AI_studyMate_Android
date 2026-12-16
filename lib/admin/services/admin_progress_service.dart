
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class AdminProgressService {
  static String get _endpoint {
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');

    // Supports baseUrl with or without the /api suffix.
    if (base.endsWith('/api')) {
      return '$base/admin/progress';
    }

    return '$base/api/admin/progress';
  }

  static Future<Map<String, dynamic>> getProgress({
    int page = 1,
    int limit = 10,
    String search = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login again. Admin authentication is required.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to get Firebase authentication token.');
    }

    final uri = Uri.parse(_endpoint).replace(
      queryParameters: {
        'page': page.toString(),
        'limit': limit.toString(),
        'search': search.trim(),
      },
    );

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(response.body);
      data = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};
    } catch (_) {
      throw Exception('Server returned an invalid response.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data['message']?.toString() ??
            'Failed to load progress reports (${response.statusCode}).',
      );
    }

    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Unable to load progress reports.',
      );
    }

    return data;
  }
}
