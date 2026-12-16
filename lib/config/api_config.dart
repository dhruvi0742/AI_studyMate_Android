
import 'package:flutter/foundation.dart';

class ApiConfig {
  // Laptop ka IPv4 address
  static const String androidHost = '10.219.78.99';

  static const int port = 5000;

  static String get baseUrl {
    // Flutter Web running on laptop
    if (kIsWeb) {
      return 'http://localhost:$port';
    }

    // Android emulator
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://$androidHost:$port';
    }

    // Other platforms
    return 'http://localhost:$port';
  }

  static String get voiceNotesUrl =>
      '$baseUrl/api/voice-notes';

  static String get voiceUploadUrl =>
      '$baseUrl/api/voice-notes/upload';
}
