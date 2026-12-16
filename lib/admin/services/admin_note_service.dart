
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class AdminNoteService {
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

  Future<Map<String, dynamic>> getNotes({
    int page = 1,
    int limit = 9,
    String search = '',
  }) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/notes',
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
        data['message'] ?? 'Unable to load student notes.',
      );
    }

    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getNoteDetail(String noteId) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/notes/$noteId',
    );

    final response = await http.get(uri, headers: headers);
    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        data['message'] ?? 'Unable to load note details.',
      );
    }

    return Map<String, dynamic>.from(data);
  }

  Future<String> deleteNote(String noteId) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/admin/notes/$noteId',
    );

    final response = await http.delete(uri, headers: headers);
    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        data['message'] ?? 'Unable to delete note.',
      );
    }

    return data['message']?.toString() ?? 'Note deleted successfully.';
  }
}
