
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class PlacementService {
  // Common API URL for Chrome and Android
  static String get baseUrl => ApiConfig.baseUrl;

  // ==========================================
  // FIREBASE AUTHENTICATION
  // ==========================================

  static Future<Map<String, String>> _getAuthHeaders({
    bool jsonContent = true,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login to continue.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Unable to verify your login. Please login again.',
      );
    }

    return {
      if (jsonContent) 'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ==========================================
  // CATEGORY-BASED QUIZ
  // ==========================================

  static Future<List<Map<String, dynamic>>> generateQuestions({
    required String category,
    int count = 20,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/placement/questions');

      final headers = await _getAuthHeaders();

      final response = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'category': category,
              'count': count,
            }),
          )
          .timeout(const Duration(seconds: 180));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          data['success'] == true) {
        final List<dynamic> result = data['questions'];

        if (result.length != count) {
          throw Exception(
            'AI did not generate all $count questions.',
          );
        }

        return result
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception(
        data['message'] ?? 'Unable to generate questions.',
      );
    } catch (e) {
      throw Exception('Placement Service Error: $e');
    }
  }

  // ==========================================
  // RESUME PDF UPLOAD AND ANALYSIS
  // ==========================================

  static Future<Map<String, dynamic>> analyzeResume({
    required String fileName,
    required List<int> fileBytes,
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/api/placement/resume/analyze',
      );

      final headers = await _getAuthHeaders(
        jsonContent: false,
      );

      final request = http.MultipartRequest('POST', uri);

      request.headers.addAll(headers);

      request.files.add(
        http.MultipartFile.fromBytes(
          'resume',
          fileBytes,
          filename: fileName,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 180),
      );

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          data['success'] == true) {
        return Map<String, dynamic>.from(
          data['analysis'],
        );
      }

      throw Exception(
        data['message'] ?? 'Resume analysis failed.',
      );
    } catch (e) {
      throw Exception('Resume Analysis Error: $e');
    }
  }

  // ==========================================
  // RESUME-BASED 20 MCQ QUESTIONS
  // ==========================================

  static Future<List<Map<String, dynamic>>>
      generateResumeQuestions({
    required Map<String, dynamic> analysis,
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/api/placement/resume/mcq',
      );

      final headers = await _getAuthHeaders();

      final response = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'analysis': analysis,
            }),
          )
          .timeout(const Duration(seconds: 180));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          data['success'] == true) {
        final List<dynamic> result = data['questions'];

        if (result.length != 20) {
          throw Exception(
            'AI did not generate all 20 resume questions.',
          );
        }

        return result
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception(
        data['message'] ?? 'Unable to generate resume quiz.',
      );
    } catch (e) {
      throw Exception('Resume Quiz Error: $e');
    }
  }

  // ==========================================
  // RESUME-BASED INTERVIEW QUESTIONS
  // ==========================================

  static Future<List<Map<String, dynamic>>>
      generateResumeInterviewQuestions({
    required Map<String, dynamic> analysis,
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/api/placement/resume/interview',
      );

      final headers = await _getAuthHeaders();

      final response = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'analysis': analysis,
            }),
          )
          .timeout(const Duration(seconds: 180));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          data['success'] == true) {
        final List<dynamic> result = data['questions'];

        if (result.length != 20) {
          throw Exception(
            'AI did not generate all 20 interview questions.',
          );
        }

        return result
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception(
        data['message'] ??
            'Unable to generate interview questions.',
      );
    } catch (e) {
      throw Exception('Interview Questions Error: $e');
    }
  }

  // ==========================================
  // SAVE QUIZ RESULT TO MONGODB
  // ==========================================

  static Future<void> saveQuizAttempt({
    required String category,
    required int score,
    required int totalQuestions,
  }) async {
    try {
      final headers = await _getAuthHeaders();

      final uri = Uri.parse('$baseUrl/api/quiz/save');

      final response = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'category': category,
              'score': score,
              'totalQuestions': totalQuestions,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 &&
          data['success'] == true) {
        return;
      }

      throw Exception(
        data['message'] ?? 'Unable to save quiz result.',
      );
    } catch (e) {
      throw Exception('Quiz Save Error: $e');
    }
  }

  // ==========================================
  // FETCH QUIZ HISTORY FROM MONGODB
  // ==========================================

  static Future<List<Map<String, dynamic>>> getQuizHistory() async {
    try {
      final headers = await _getAuthHeaders();

      final uri = Uri.parse('$baseUrl/api/quiz/history');

      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 &&
          data['success'] == true) {
        final List<dynamic> history = data['history'] ?? [];

        return history
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception(
        data['message'] ?? 'Unable to fetch quiz history.',
      );
    } catch (e) {
      throw Exception('Quiz History Error: $e');
    }
  }
}
