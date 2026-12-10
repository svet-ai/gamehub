import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'env.dart';
import 'local_store.dart';

/// An error with a translation key (see lib/l10n/strings.dart, keys starting with `err_`).
class AppError implements Exception {
  final String code;
  final String? detail;
  const AppError(this.code, [this.detail]);
  @override
  String toString() => 'AppError($code${detail == null ? '' : ': $detail'})';
}

AppError mapError(Object e) {
  if (e is AppError) return e;
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('banned')) return const AppError('err_blocked');
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return const AppError('err_invalid_credentials');
    }
    return AppError('err_auth', e.message);
  }
  if (e is FunctionException) {
    final details = e.details;
    final code = details is Map ? details['error']?.toString() : null;
    return AppError(code == null ? 'err_server' : 'err_$code', details?.toString());
  }
  if (e is PostgrestException) {
    for (final code in const ['ADMIN_ONLY', 'ACCOUNT_INACTIVE', 'ACCOUNT_NOT_READY', 'NO_PERMISSION', 'VALIDATION']) {
      if (e.message.contains(code)) return AppError('err_$code', e.message);
    }
    return AppError('err_server', e.message);
  }
  if (e is SocketException || e is TimeoutException || e.toString().contains('SocketException')) {
    return const AppError('err_network');
  }
  return AppError('err_unknown', e.toString());
}

/// Login, session tracking (heartbeat), forced password change and logout.
/// Admin rights are never decided here: every admin action is re-checked on the server.
class AuthService {
  AuthService({required this.store, this.client});

  final LocalStore store;
  final SupabaseClient? client;

  Profile? profile;
  String? _sessionId;
  Timer? _heartbeat;
  DateTime? _pausedAt;
  void Function(String reason)? onForcedLogout;
  void Function(Profile profile)? onProfileChanged;

  bool get hasSession => client?.auth.currentSession != null;

  Future<({String device, String platform, String version})> _deviceInfo() async {
    var device = 'unknown';
    var platform = Platform.operatingSystem;
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        device = '${a.manufacturer} ${a.model} (Android ${a.version.release})';
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        device = '${i.utsname.machine} (iOS ${i.systemVersion})';
      }
    } catch (_) {}
    var version = '';
    try {
      final p = await PackageInfo.fromPlatform();
      version = '${p.version}+${p.buildNumber}';
    } catch (_) {}
    return (device: device, platform: platform, version: version);
  }

  /// Restores a saved session at app start (works offline with the cached profile).
  Future<Profile?> restore() async {
    if (!hasSession) return null;
    final cached = await store.read('profile');
    if (cached is Map) profile = Profile.fromJson(Map<String, dynamic>.from(cached));
    try {
      await _loadProfile();
      if (profile != null && !profile!.isActive) {
        await logout(reason: 'blocked');
        throw const AppError('err_blocked');
      }
      await _startSession();
    } on AppError {
      rethrow;
    } catch (_) {
      // offline: keep cached profile; tracking resumes when online
    }
    return profile;
  }

  Future<Profile> login(String username, String password) async {
    final c = client;
    if (c == null) throw const AppError('err_not_configured');
    final name = username.trim();
    if (name.isEmpty || password.isEmpty) throw const AppError('err_required');
    try {
      await c.auth.signInWithPassword(email: Env.emailFor(name), password: password);
      await _loadProfile();
    } catch (e) {
      await c.auth.signOut().catchError((_) {});
      throw mapError(e);
    }
    final p = profile;
    if (p == null) {
      await c.auth.signOut();
      throw const AppError('err_no_profile');
    }
    if (!p.isActive) {
      await c.auth.signOut();
      throw const AppError('err_blocked');
    }
    await _startSession();
    return p;
  }

  Future<void> _loadProfile() async {
    final c = client!;
    final uid = c.auth.currentUser?.id;
    if (uid == null) return;
    final row = await c.from('profiles').select().eq('id', uid).maybeSingle();
    if (row == null) {
      profile = null;
      return;
    }
    profile = Profile.fromJson(row);
    await store.write('profile', profile!.toJson());
    onProfileChanged?.call(profile!);
  }

  Future<void> refreshProfile() async {
    try {
      await _loadProfile();
    } catch (_) {}
  }

  Future<void> _startSession() async {
    final c = client;
    if (c == null) return;
    final info = await _deviceInfo();
    _sessionId = await c.rpc('session_start', params: {
      'p_device': info.device,
      'p_platform': info.platform,
      'p_app_version': info.version,
    }) as String?;
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 60), (_) => _beat());
  }

  Future<void> _beat() async {
    final c = client;
    final sid = _sessionId;
    if (c == null || sid == null) return;
    try {
      final res = Map<String, dynamic>.from(await c.rpc('session_heartbeat', params: {'p_session': sid}) as Map);
      if (res['status'] == 'blocked') {
        await logout(reason: 'blocked');
        onForcedLogout?.call('err_blocked');
        return;
      }
      final p = profile;
      if (p != null &&
          (res['must_change_password'] != p.mustChangePassword || res['role'] != p.role)) {
        await _loadProfile();
      }
    } catch (e) {
      if (e is PostgrestException && e.message.contains('NO_PROFILE')) {
        await logout(reason: 'deleted');
        onForcedLogout?.call('err_no_profile');
      }
    }
  }

  /// App lifecycle: stop counting time in the background; a long pause starts a new session.
  Future<void> onPaused() async {
    _pausedAt = DateTime.now();
    _heartbeat?.cancel();
    await _beat();
  }

  Future<void> onResumed() async {
    if (!hasSession || profile == null) return;
    final paused = _pausedAt;
    _pausedAt = null;
    try {
      if (paused != null && DateTime.now().difference(paused).inMinutes >= 30) {
        if (_sessionId != null) {
          await client?.rpc('session_end', params: {'p_session': _sessionId, 'p_reason': 'timeout'});
        }
        await _startSession();
      } else {
        await _beat();
        _heartbeat?.cancel();
        _heartbeat = Timer.periodic(const Duration(seconds: 60), (_) => _beat());
      }
    } catch (_) {}
  }

  Future<void> changePassword(String current, String next) async {
    final c = client;
    if (c == null) throw const AppError('err_not_configured');
    try {
      await c.functions.invoke('change-password', body: {'current_password': current, 'new_password': next});
      await c.auth.refreshSession();
      await _loadProfile();
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<void> setLanguage(String lang) async {
    try {
      await client?.rpc('set_my_language', params: {'p_lang': lang});
    } catch (_) {}
  }

  bool _signingOut = false;

  /// True while this device is ending the session itself (manual logout or a detected block).
  bool get signingOut => _signingOut;

  /// Ends the session on the server and on this device. Learning data stays stored; only the
  /// cached profile and the auth tokens are removed.
  Future<void> logout({String reason = 'logout'}) async {
    _signingOut = true;
    try {
      await _logout(reason);
    } finally {
      _signingOut = false;
    }
  }

  Future<void> _logout(String reason) async {
    _heartbeat?.cancel();
    final c = client;
    if (c != null) {
      if (_sessionId != null) {
        try {
          await c.rpc('session_end', params: {'p_session': _sessionId, 'p_reason': reason});
        } catch (_) {}
      }
      try {
        await c.auth.signOut();
      } catch (_) {}
    }
    _sessionId = null;
    profile = null;
    await store.delete('profile');
  }

  void dispose() => _heartbeat?.cancel();
}
