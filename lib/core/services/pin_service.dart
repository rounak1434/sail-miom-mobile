import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../storage/token_storage.dart';

/// Result of a PIN verification attempt.
enum PinResult { ok, wrong, lockedOut }

/// Secure 6-digit quick-unlock PIN.
///
/// Storage rules (see requirements §D):
/// - The plaintext PIN is NEVER persisted or logged.
/// - Only a per-device random salt + `SHA-256(salt + pin)` hash are stored, and
///   only inside [TokenStorage] (OS-encrypted secure storage), never SharedPreferences.
/// - Wrong attempts are counted; after [maxAttempts] the caller must force a full
///   re-login (which clears local auth state).
class PinService {
  PinService._();

  static const int pinLength = 6;
  static const int maxAttempts = 5;

  static final _storage = TokenStorage.instance;

  static bool isValidFormat(String pin) =>
      pin.length == pinLength && RegExp(r'^\d{6}$').hasMatch(pin);

  static Future<bool> isSet() => _storage.isPinSet();

  /// Hash with a fresh random salt and persist. Returns false on bad format.
  static Future<bool> setPin(String pin) async {
    if (!isValidFormat(pin)) return false;
    final salt = _randomSalt();
    final hash = _hash(pin, salt);
    await _storage.savePin(hash: hash, salt: salt);
    return true;
  }

  /// Verify [pin]. On success resets the attempt counter; on failure increments
  /// it and reports [PinResult.lockedOut] once [maxAttempts] is reached.
  static Future<PinResult> verify(String pin) async {
    final hash = await _storage.getPinHash();
    final salt = await _storage.getPinSalt();
    if (hash == null || salt == null) return PinResult.wrong;

    final ok = _constantTimeEquals(_hash(pin, salt), hash);
    if (ok) {
      await _storage.setPinAttempts(0);
      return PinResult.ok;
    }
    final attempts = (await _storage.getPinAttempts()) + 1;
    await _storage.setPinAttempts(attempts);
    return attempts >= maxAttempts ? PinResult.lockedOut : PinResult.wrong;
  }

  static Future<int> attemptsRemaining() async =>
      maxAttempts - (await _storage.getPinAttempts());

  static Future<void> clear() => _storage.clearPin();

  // ── internals ──
  static String _hash(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static String _randomSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Length-constant comparison to avoid timing leaks on the hash compare.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
