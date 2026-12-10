import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the Supabase session (access + refresh token) in the platform's secure storage:
/// Android Keystore-backed encryption, iOS Keychain. The session survives closing the app,
/// removing it from recent apps, rebooting the phone and installing an APK update; only an
/// explicit logout or a server-side revocation removes it.
class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({required this.persistSessionKey, FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: false),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  /// Same key that supabase_flutter uses by default, so a session saved by an older build is migrated.
  final String persistSessionKey;
  final FlutterSecureStorage _storage;

  static String defaultKeyFor(String supabaseUrl) =>
      'sb-${Uri.parse(supabaseUrl).host.split('.').first}-auth-token';

  @override
  Future<void> initialize() async {
    // One-time migration from plain SharedPreferences (older builds) into secure storage.
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(persistSessionKey);
      if (legacy != null) {
        if (await _storage.read(key: persistSessionKey) == null) {
          await _storage.write(key: persistSessionKey, value: legacy);
        }
        await prefs.remove(persistSessionKey);
      }
    } catch (_) {}
  }

  @override
  Future<bool> hasAccessToken() async => (await _read()) != null;

  @override
  Future<String?> accessToken() => _read();

  @override
  Future<void> removePersistedSession() => _storage.delete(key: persistSessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: persistSessionKey, value: persistSessionString);

  Future<String?> _read() async {
    try {
      final v = await _storage.read(key: persistSessionKey);
      if (v == null || v.isEmpty) return null;
      jsonDecode(v); // corrupted value: treat as no session instead of crashing at start-up
      return v;
    } catch (_) {
      return null;
    }
  }
}
