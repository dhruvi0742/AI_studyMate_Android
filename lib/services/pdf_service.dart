
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/api_config.dart';

class PDFService {
  // Common API URL for Chrome and Android
  static String get baseUrl => ApiConfig.baseUrl;

  // Maximum PDF file size: 20 MB
  static const int maxPdfSize = 20 * 1024 * 1024;

  static Future<Map<String, dynamic>> summarizePDF(
    PlatformFile file,
  ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please login to summarize PDF.');
      }

      final idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        throw Exception('Unable to get authentication token.');
      }

      final fileBytes = await file.readAsBytes();

      if (fileBytes.isEmpty) {
        throw Exception('Selected PDF is empty.');
      }

      // PDF size validation: Maximum 20 MB
      if (fileBytes.length > maxPdfSize) {
        throw Exception(
          'PDF size must not exceed 20 MB.',
        );
      }

      final uri = Uri.parse('$baseUrl/api/pdf/upload');
      final request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] = 'Bearer $idToken';

      request.files.add(
        http.MultipartFile.fromBytes(
          'pdf',
          fileBytes,
          filename: file.name,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 180),
      );

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if ((response.statusCode == 200 ||
              response.statusCode == 201) &&
          data['success'] == true) {
        final pdf = Map<String, dynamic>.from(
          data['pdf'] ?? {},
        );

        return {
          'success': true,
          'message': data['message'] ??
              'PDF summarized successfully.',
          'id': pdf['id']?.toString() ?? '',
          'fileName': pdf['originalName']?.toString() ?? file.name,
          'totalPages': pdf['pages'] ?? 0,
          'summary': pdf['summary']?.toString() ?? '',
          'importantPoints': pdf['importantPoints'] ?? [],
          'keyTopics': pdf['keyTopics'] ?? [],
          'topicSummaries': pdf['topicSummaries'] ?? [],
          'status': pdf['status']?.toString() ?? '',
        };
      }

      throw Exception(
        data['message'] ?? 'PDF summarization failed.',
      );
    } catch (e) {
      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}
