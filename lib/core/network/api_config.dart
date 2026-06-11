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

  /// Google OAuth **Web** client id (from Google Cloud Console). Passed to the
  /// google_sign_in plugin as `serverClientId`, so the ID token's audience is
  /// this web client id — which is exactly what the backend validates
  /// GOOGLE_CLIENT_ID against. The Android Debug/Release OAuth clients are
  /// matched separately by package name + SHA-1, not used here.
  static const String googleServerClientId =
      '483588481831-560lb3vupj36rc894kotha97m159t9in.apps.googleusercontent.com';
  static bool get googleConfigured => googleServerClientId.isNotEmpty;
}
