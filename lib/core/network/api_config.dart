import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kReleaseMode;

class ApiConfig {
  /// Release builds talk to the production backend. Debug builds auto-detect
  /// local dev (Android emulator → 10.0.2.2, other targets → localhost), so
  /// `flutter run` still works against a local server.
  static String get baseUrl {
    if (kReleaseMode) return 'https://sail-miom.ddns.net';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:5000';
    } catch (_) {
      // Platform not available on web.
    }
    return 'http://localhost:5000';
  }

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Google OAuth Web client id (from Google Cloud Console). Empty until the
  /// Cloud project is set up — when empty, the "Continue with Google" button is
  /// still shown but tapping it reports that Google Sign-In isn't configured.
  static const String googleServerClientId = '';
  static bool get googleConfigured => googleServerClientId.isNotEmpty;
}
