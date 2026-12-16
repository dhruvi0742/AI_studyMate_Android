
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AIChatService {
  static String get baseUrl => ApiConfig.baseUrl;

  // ==========================================
  // AUTHENTICATION HEADERS
  // ==========================================

  static Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login to use AI Chat.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to get Firebase authentication token.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ==========================================
  // RESPONSE DECODER
  // ==========================================

  static Map<String, dynamic> _decode(
    http.Response response,
  ) {
    Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid response.');
      }

      data = decoded;
    } catch (_) {
      throw Exception(
        'Server returned invalid response. HTTP ${response.statusCode}.',
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['success'] != true) {
      throw Exception(
        data['message']?.toString() ??
            'Request failed. HTTP ${response.statusCode}.',
      );
    }

    return data;
  }

  // ==========================================
  // CREATE CHAT
  // ==========================================

  static Future<Map<String, dynamic>> createChat({
    String title = 'New Chat',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/chat'),
          headers: await _headers(),
          body: jsonEncode({'title': title}),
        )
        .timeout(const Duration(seconds: 30));

    final data = _decode(response);

    if (data['chat'] is! Map) {
      throw Exception('Chat was not returned by server.');
    }

    return Map<String, dynamic>.from(data['chat'] as Map);
  }

  // ==========================================
  // GET ALL CHATS
  // ==========================================

  static Future<List<Map<String, dynamic>>> getChats() async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/api/chat'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 30));

    final data = _decode(response);
    final chats = data['chats'];

    if (chats is! List) {
      return [];
    }

    return chats
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // ==========================================
  // GET SINGLE CHAT
  // ==========================================

  static Future<Map<String, dynamic>> getChat(
    String chatId,
  ) async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/api/chat/$chatId'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 30));

    final data = _decode(response);

    if (data['chat'] is! Map) {
      throw Exception('Chat not found.');
    }

    return Map<String, dynamic>.from(data['chat'] as Map);
  }

  // ==========================================
  // SEND MESSAGE
  // ==========================================

  static Future<Map<String, dynamic>> sendMessage({
    required String chatId,
    required String message,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/chat/message'),
          headers: await _headers(),
          body: jsonEncode({
            'chatId': chatId,
            'message': message,
          }),
        )
        .timeout(const Duration(seconds: 120));

    return _decode(response);
  }

  // ==========================================
  // RENAME CHAT
  // ==========================================

  static Future<void> renameChat({
    required String chatId,
    required String title,
  }) async {
    final response = await http
        .patch(
          Uri.parse('$baseUrl/api/chat/$chatId'),
          headers: await _headers(),
          body: jsonEncode({'title': title}),
        )
        .timeout(const Duration(seconds: 30));

    _decode(response);
  }

  // ==========================================
  // DELETE CHAT
  // ==========================================

  static Future<void> deleteChat(String chatId) async {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/api/chat/$chatId'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 30));

    _decode(response);
  }
}
