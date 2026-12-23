import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers who is signed in on this device, in the platform's secure storage (Android
/// Keystore-backed encryption, iOS Keychain). It survives closing the app, removing it from
/// recent apps, rebooting the phone and installing an APK update; only an explicit logout or a
/// security revocation (blocked/deleted account) clears it.
class SecureSessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: false),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  static const key = 'elanplair_session';
  final FlutterSecureStorage _storage;

  Future<({String userId, String sessionId, String? token})?> read() async {
    try {
      final v = await _storage.read(key: key);
      if (v == null || v.isEmpty) return null;
      final m = jsonDecode(v) as Map;
      return (userId: m['user_id'] as String, sessionId: m['session_id'] as String, token: m['token'] as String?);
    } catch (_) {
      return null; // corrupted value: treat as signed out instead of crashing at start-up
    }
  }

  /// [token] is the online session token (only when the app uses the online API).
  Future<void> write(String userId, String sessionId, {String? token}) => _storage.write(
      key: key, value: jsonEncode({'user_id': userId, 'session_id': sessionId, 'token': ?token}));

  Future<void> clear() => _storage.delete(key: key);
}
