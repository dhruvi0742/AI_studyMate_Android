import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class AdminUserService {
  Future<Map<String, dynamic>> getUsers({
    int page = 1,
    int limit = 10,
    String search = '',
    String role = 'All Roles',
    String status = 'All Status',
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('Please login again.');
    }

    final token = await currentUser.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Authentication token is missing.');
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/users',
    ).replace(
      queryParameters: {
        'page': page.toString(),
        'limit': limit.toString(),
        'search': search,
        'role': role,
        'status': status,
      },
    );

    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 30));

    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      return data;
    }

    throw Exception(
      data['message'] ?? 'Unable to load users.',
    );
  }

  Future<void> updateUserStatus({
    required String userId,
    required bool isActive,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('Please login again.');
    }

    final token = await currentUser.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Authentication token is missing.');
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/users/$userId/status',
    );

    final response = await http.patch(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'isActive': isActive,
      }),
    ).timeout(const Duration(seconds: 30));

    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      return;
    }

    throw Exception(
      data['message'] ?? 'Unable to update user status.',
    );
  }

  Map<String, dynamic> _decodeResponse(
    http.Response response,
  ) {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    } catch (_) {
      throw Exception(
        'Invalid server response (${response.statusCode}).',
      );
    }
  }
}
