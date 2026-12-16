
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class NotesService {
  // Common API URL for Chrome and Android
  static String get baseUrl => ApiConfig.baseUrl;

  // Firebase authentication token
  Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login to continue.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to get Firebase authentication token.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // Handle API response
  dynamic _handleResponse(http.Response response) {
    final body = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : {};

    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      return body;
    }

    final message = body is Map
        ? body['message'] ?? body['error']
        : null;

    throw Exception(
      message ?? 'Request failed: ${response.statusCode}',
    );
  }

  // Extract note from API response
  Map<String, dynamic> _extractNote(dynamic response) {
    if (response is Map) {
      final data = response['data'] ?? response['note'];

      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return Map<String, dynamic>.from(response);
    }

    throw Exception('Invalid note response from server.');
  }

  // GET: Fetch all notes
  Future<List<Map<String, dynamic>>> getNotes() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/notes'),
      headers: await _headers(),
    );

    final result = _handleResponse(response);

    dynamic notes;

    if (result is List) {
      notes = result;
    } else if (result is Map) {
      notes = result['notes'] ??
          result['data'] ??
          result['results'] ??
          [];
    }

    if (notes is! List) {
      throw Exception('Unable to load notes.');
    }

    return notes
        .whereType<Map>()
        .map((note) => Map<String, dynamic>.from(note))
        .toList();
  }

  // POST: Create manual note
  Future<Map<String, dynamic>> createNote({
    required String title,
    required String content,
    required String category,
    String language = 'English',
    String topic = 'General',
    List<String> tags = const [],
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/notes'),
      headers: await _headers(),
      body: jsonEncode({
        'title': title,
        'content': content,
        'category': category,
        'language': language,
        'topic': topic,
        'tags': tags,
      }),
    );

    return _extractNote(_handleResponse(response));
  }

  // POST: Generate AI note
  Future<Map<String, dynamic>> generateNote({
    required String category,
    required String language,
    required String topic,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/notes/generate'),
      headers: await _headers(),
      body: jsonEncode({
        'category': category,
        'language': language,
        'topic': topic,
      }),
    );

    return _extractNote(_handleResponse(response));
  }

  // PUT: Update note
  Future<Map<String, dynamic>> updateNote({
    required String noteId,
    required String title,
    required String content,
    required String category,
    String language = 'English',
    String topic = 'General',
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/notes/$noteId'),
      headers: await _headers(),
      body: jsonEncode({
        'title': title,
        'content': content,
        'category': category,
        'language': language,
        'topic': topic,
      }),
    );

    return _extractNote(_handleResponse(response));
  }

  // PATCH: Pin note
  Future<void> togglePin(String noteId) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/api/notes/$noteId/pin'),
      headers: await _headers(),
    );

    _handleResponse(response);
  }

  // PATCH: Favorite note
  Future<void> toggleFavorite(String noteId) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/api/notes/$noteId/favorite'),
      headers: await _headers(),
    );

    _handleResponse(response);
  }

  // DELETE: Delete note
  Future<void> deleteNote(String noteId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/notes/$noteId'),
      headers: await _headers(),
    );

    _handleResponse(response);
  }

  // GET: Note statistics
  Future<Map<String, dynamic>> getStats() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/notes/stats'),
      headers: await _headers(),
    );

    final result = _handleResponse(response);

    if (result is Map) {
      final data = result['data'] ?? result['stats'] ?? result;
      return Map<String, dynamic>.from(data);
    }

    return {};
  }
}
