import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  TokenStorage._();
  static final TokenStorage instance = TokenStorage._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _kToken = 'jwt.token';
  static const _kRefresh = 'jwt.refresh';
  static const _kUserJson = 'auth.user_json';
  static const _kBiometric = 'auth.biometric_enabled';
  // Quick-unlock PIN: only a salted SHA-256 hash + its salt are ever stored,
  // inside the OS-encrypted secure storage. The plaintext PIN never persists.
  static const _kPinHash = 'auth.pin_hash';
  static const _kPinSalt = 'auth.pin_salt';
  static const _kPinAttempts = 'auth.pin_attempts';

  Future<void> saveTokens({required String token, String? refreshToken}) async {
    await _storage.write(key: _kToken, value: token);
    if (refreshToken != null) {
      await _storage.write(key: _kRefresh, value: refreshToken);
    }
  }

  Future<void> saveUserJson(String json) =>
      _storage.write(key: _kUserJson, value: json);

  Future<String?> getToken() => _storage.read(key: _kToken);
  Future<String?> getRefreshToken() => _storage.read(key: _kRefresh);
  Future<String?> getUserJson() => _storage.read(key: _kUserJson);

  Future<bool> isBiometricEnabled() async =>
      (await _storage.read(key: _kBiometric)) == 'true';
  Future<void> setBiometricEnabled(bool enabled) =>
      _storage.write(key: _kBiometric, value: enabled ? 'true' : 'false');

  // ── Quick-unlock PIN (salted hash only — never the plaintext) ──
  Future<void> savePin({required String hash, required String salt}) async {
    await _storage.write(key: _kPinHash, value: hash);
    await _storage.write(key: _kPinSalt, value: salt);
    await _storage.delete(key: _kPinAttempts);
  }

  Future<String?> getPinHash() => _storage.read(key: _kPinHash);
  Future<String?> getPinSalt() => _storage.read(key: _kPinSalt);
  Future<bool> isPinSet() async =>
      (await _storage.read(key: _kPinHash))?.isNotEmpty ?? false;

  Future<int> getPinAttempts() async =>
      int.tryParse(await _storage.read(key: _kPinAttempts) ?? '0') ?? 0;
  Future<void> setPinAttempts(int n) =>
      _storage.write(key: _kPinAttempts, value: '$n');

  Future<void> clearPin() async {
    await _storage.delete(key: _kPinHash);
    await _storage.delete(key: _kPinSalt);
    await _storage.delete(key: _kPinAttempts);
  }

  Future<void> clear() async {
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kRefresh);
    await _storage.delete(key: _kUserJson);
    // Reset all local auth state on logout so the next user starts fresh.
    await _storage.delete(key: _kBiometric);
    await clearPin();
  }
}
