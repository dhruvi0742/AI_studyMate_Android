
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class AdminChatService {
  Future<Map<String, String>> _getHeaders() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login again.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Authentication token is missing.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> getChats({
    int page = 1,
    int limit = 10,
    String search = '',
  }) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/chats',
    ).replace(
      queryParameters: {
        'page': page.toString(),
        'limit': limit.toString(),
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    final response = await http.get(uri, headers: headers);

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        data['message'] ?? 'Unable to load chat history.',
      );
    }

    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getChatDetail(
    String chatId,
  ) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/chats/$chatId',
    );

    final response = await http.get(uri, headers: headers);

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        data['message'] ?? 'Unable to load chat details.',
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
