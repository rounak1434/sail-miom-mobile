import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../storage/token_storage.dart';

/// Thin wrapper around local_auth for fingerprint / face unlock, plus the
/// persisted "is biometric login enabled" preference.
class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// True only if the device supports biometrics AND the user has enrolled at
  /// least one (so we never lock someone out of a device that can't unlock).
  static Future<bool> isAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  /// Prompts the OS biometric dialog. Returns true only on a successful match.
  static Future<bool> authenticate({
    String reason = 'Authenticate to continue',
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isEnabled() =>
      TokenStorage.instance.isBiometricEnabled();

  static Future<void> setEnabled(bool enabled) =>
      TokenStorage.instance.setBiometricEnabled(enabled);
}
