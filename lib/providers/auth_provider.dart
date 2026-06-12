import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/services/pin_service.dart';
import '../core/services/push_service.dart';
import '../core/storage/token_storage.dart';
import '../data/models/user.dart';
import 'drawing_provider.dart';

/// Outcome of a "Continue with Google" attempt, so the UI can show the right
/// message without knowing the wire details.
enum GoogleSignInOutcome { success, pending, notConfigured, cancelled, failed }

class AuthProvider extends ChangeNotifier {
  bool _initialized = false;
  bool _isLoading = false;
  UserModel? _user;
  String? _lastError;
  bool _needsPinSetup = false;

  bool get isInitialized => _initialized;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  UserModel? get user => _user;
  String? get lastError => _lastError;

  /// True right after a fresh login when no quick-unlock PIN exists yet — the
  /// router uses this to route once through the PIN-setup onboarding.
  bool get needsPinSetup => _needsPinSetup;
  void completePinSetup() {
    _needsPinSetup = false;
    notifyListeners();
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      // Read both keys concurrently (each pays platform-channel latency).
      final results = await Future.wait([
        TokenStorage.instance.getUserJson(),
        TokenStorage.instance.getToken(),
      ]);
      final json = results[0];
      final token = results[1];
      if (json != null && token != null && token.isNotEmpty) {
        _user = UserModel.fromJson(jsonDecode(json) as Map<String, dynamic>);
        // Push registration for an already-logged-in device is kicked off by the
        // splash AFTER navigation (see _startBackgroundServices), so it never
        // contends with the secure-storage reads on the startup/auth path.
      }
    } catch (e) {
      debugPrint('AuthProvider.init error: $e');
    }
    _initialized = true;
    notifyListeners();
  }

  Future<bool> login({required String identifier, required String password}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.login,
        // Backend auto-detects email vs phone from the identifier.
        data: {'identifier': identifier.trim(), 'password': password},
      );
      final data = resp.data as Map<String, dynamic>;
      if (data['success'] != true) {
        _lastError = data['message'] as String? ?? 'Login failed';
        return false;
      }
      final token = data['token'] as String;
      final refresh = data['refreshToken'] as String?;
      final userJson = data['user'] as Map<String, dynamic>;
      await TokenStorage.instance.saveTokens(token: token, refreshToken: refresh);
      await TokenStorage.instance.saveUserJson(jsonEncode(userJson));
      _user = UserModel.fromJson(userJson);
      // First login on this device with no quick-unlock PIN → run PIN onboarding.
      _needsPinSetup = !(await PinService.isSet());
      // Register this device for targeted push notifications.
      PushService.registerWithBackend();
      // If the app was launched by tapping a push while logged out, honour it now.
      PushService.flushPending();
      return true;
    } catch (e) {
      _lastError = extractError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Requests an email-based password reset. The backend always responds 200
  /// with a generic message (no account enumeration), so this returns true
  /// whenever the request was accepted. The UI shows a "check your email" note.
  Future<bool> requestPasswordReset(String email) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.forgotPassword,
        data: {'email': email.trim()},
      );
      final data = resp.data as Map<String, dynamic>;
      if (data['success'] != true) {
        _lastError = data['message'] as String? ?? 'Could not send reset email';
        return false;
      }
      return true;
    } catch (e) {
      _lastError = extractError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Runs the Google Sign-In flow and exchanges the ID token with the backend.
  /// Never throws — returns a [GoogleSignInOutcome] for the UI to act on. A brand
  /// new Google user becomes PENDING and must be approved by an admin; an
  /// existing active account simply logs in. (Civilian Google signup was
  /// removed — civilians file complaints as guests.)
  Future<GoogleSignInOutcome> loginWithGoogle() async {
    if (!ApiConfig.googleConfigured) return GoogleSignInOutcome.notConfigured;
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final gsi = GoogleSignIn(
        serverClientId: ApiConfig.googleServerClientId,
        scopes: const ['email', 'profile'],
      );
      // Sign out first so the account picker always shows (avoids silently
      // reusing a stale cached account from a previous run).
      await gsi.signOut();
      final account = await gsi.signIn();
      if (account == null) return GoogleSignInOutcome.cancelled; // user backed out
      final gAuth = await account.authentication;
      final idToken = gAuth.idToken;
      if (idToken == null) {
        _lastError = 'Could not obtain a Google token. Try again.';
        return GoogleSignInOutcome.failed;
      }

      final resp = await ApiClient.instance.dio.post(
        ApiEndpoints.googleAuth,
        data: {'idToken': idToken},
      );
      final data = resp.data as Map<String, dynamic>;
      if (data['success'] != true) {
        _lastError = data['message'] as String? ?? 'Google sign-in failed';
        return GoogleSignInOutcome.failed;
      }
      final token = data['token'] as String;
      final refresh = data['refreshToken'] as String?;
      final userJson = data['user'] as Map<String, dynamic>;
      await TokenStorage.instance.saveTokens(token: token, refreshToken: refresh);
      await TokenStorage.instance.saveUserJson(jsonEncode(userJson));
      _user = UserModel.fromJson(userJson);
      _needsPinSetup = !(await PinService.isSet());
      PushService.registerWithBackend();
      PushService.flushPending();
      return GoogleSignInOutcome.success;
    } on DioException catch (e) {
      // Backend returns 403 { pending: true } for a not-yet-approved account.
      final body = e.response?.data;
      if (e.response?.statusCode == 403 &&
          body is Map &&
          body['pending'] == true) {
        _lastError = body['message'] as String? ??
            'Your account is awaiting administrator approval.';
        return GoogleSignInOutcome.pending;
      }
      _lastError = extractError(e);
      return GoogleSignInOutcome.failed;
    } catch (e) {
      _lastError = extractError(e);
      return GoogleSignInOutcome.failed;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await ApiClient.instance.dio.post(ApiEndpoints.logout);
    } catch (_) {
      // best-effort; still clear local session below
    }
    await TokenStorage.instance.clear();
    // Time-limited offline access: a signed-out device keeps no downloaded drawings.
    await DrawingProvider.purgeAllDownloadedDrawings();
    await PushService.unregister();
    _user = null;
    _needsPinSetup = false;
    notifyListeners();
  }

  /// Called by the Dio interceptor on 401.
  void onSessionExpired() {
    _user = null;
    notifyListeners();
  }
}
