import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:package_info_plus/package_info_plus.dart';

import '../logic/exam_engine.dart' show newUuid;
import '../models/models.dart';
import 'api_client.dart';
import 'local_db.dart';
import 'local_store.dart';
import 'password_hasher.dart';
import 'secure_session_storage.dart';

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
  if ((!kIsWeb && e is SocketException) || e is TimeoutException || e.toString().contains('SocketException')) {
    return const AppError('err_network');
  }
  return AppError('err_unknown', e.toString());
}

final usernamePattern = RegExp(r'^[A-Za-z0-9_.-]{3,32}$');

/// Password policy for account creation, resets and changes.
String? passwordProblem(String pw) {
  if (pw.length < 8 || pw.length > 72) return 'err_PASSWORD_LENGTH';
  if (!RegExp(r'[A-Za-z]').hasMatch(pw) || !RegExp(r'[0-9]').hasMatch(pw)) return 'err_PASSWORD_WEAK';
  return null;
}

/// Login, persistent sessions, password changes and logout.
///
/// Online (when [api] is set) the accounts live in the shared MySQL database behind the API: the
/// device keeps only the session token (in secure storage) and a copy of the profile, so the app
/// still opens without a connection. Offline (no API configured) accounts live in [LocalDb] with
/// PBKDF2 password hashes, as in earlier versions.
class AuthService {
  AuthService({required this.store, required this.db, SecureSessionStorage? sessionStorage, this.api})
      : _sessions = sessionStorage ?? SecureSessionStorage();

  final LocalStore store;
  final LocalDb db;
  final SecureSessionStorage _sessions;
  final ApiClient? api;

  bool get online => api != null;
  static const _profileCacheKey = 'online_profile';

  Profile? profile;
  String? _sessionId;
  Timer? _heartbeat;
  DateTime? _pausedAt;
  DateTime? _lastBeat;
  void Function(String reason)? onForcedLogout;
  void Function(Profile profile)? onProfileChanged;

  static const maxFailedAttempts = 5;
  static const lockout = Duration(minutes: 5);

  bool get needsSetup => !online && !db.hasAccounts;

  Future<({String device, String platform, String version})> _deviceInfo() async {
    var device = 'unknown';
    var platform = kIsWeb ? 'web' : Platform.operatingSystem;
    try {
      final info = DeviceInfoPlugin();
      if (kIsWeb) {
        final w = await info.webBrowserInfo;
        device = '${w.browserName.name} (${w.platform ?? 'web'})';
      } else if (Platform.isAndroid) {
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

  void _setProfile(Map<String, dynamic> account) {
    profile = Profile.fromJson(LocalDb.publicProfile(account));
    onProfileChanged?.call(profile!);
  }

  /// First start on a new device: the person setting it up creates the administrator account.
  /// No credentials are built into the app.
  Future<Profile> setupAdmin(String username, String password) async {
    if (db.hasAccounts) throw const AppError('err_ADMIN_EXISTS');
    final name = username.trim();
    if (!usernamePattern.hasMatch(name)) throw const AppError('err_INVALID_USERNAME');
    final problem = passwordProblem(password);
    if (problem != null) throw AppError(problem);
    final now = DateTime.now().toUtc().toIso8601String();
    final account = <String, dynamic>{
      'id': newUuid(),
      'username': name,
      'full_name': null,
      'role': 'admin',
      'status': 'active',
      'must_change_password': false,
      'permissions': <String, dynamic>{},
      'preferred_lang': 'kk',
      'created_at': now,
      'created_by': null,
      'login_count': 0,
      'total_seconds': 0,
      'password': PasswordHasher.hash(password),
    };
    db.accounts.add(account);
    await db.saveAccounts();
    await db.logAudit(account, 'bootstrap_admin', target: account);
    return login(name, password);
  }

  /// Restores the saved session at app start, so closing the app never logs the user out.
  Future<Profile?> restore() async {
    final saved = await _sessions.read();
    if (saved == null) return null;
    if (online) return _restoreOnline(saved);
    final account = db.accountById(saved.userId);
    if (account == null) {
      await _sessions.clear();
      throw const AppError('err_no_profile');
    }
    if (account['status'] != 'active') {
      await _endSession('blocked');
      await _sessions.clear();
      throw const AppError('err_blocked');
    }
    _sessionId = saved.sessionId;
    _setProfile(account);
    await _touchSession(resume: true);
    _startHeartbeat();
    return profile;
  }

  Future<Profile> login(String username, String password) async {
    final name = username.trim();
    if (name.isEmpty || password.isEmpty) throw const AppError('err_required');
    if (online) return _loginOnline(name, password);
    final key = name.toLowerCase();
    final failed = db.failedLogins[key];
    final lockedUntil = DateTime.tryParse(failed?['locked_until']?.toString() ?? '');
    if (lockedUntil != null && DateTime.now().toUtc().isBefore(lockedUntil)) {
      throw const AppError('err_LOCKED_OUT');
    }
    final account = db.accountByUsername(name);
    final ok = account != null && PasswordHasher.verify(password, account['password'] as Map<String, dynamic>?);
    final info = await _deviceInfo();
    if (!ok) {
      final count = ((failed?['count'] as num?)?.toInt() ?? 0) + 1;
      db.failedLogins[key] = {
        'count': count >= maxFailedAttempts ? 0 : count,
        if (count >= maxFailedAttempts) 'locked_until': DateTime.now().toUtc().add(lockout).toIso8601String(),
      };
      await db.saveFailedLogins();
      if (account != null) await db.logEvent(account['id'] as String, 'login_failed', device: info.device, platform: info.platform);
      throw const AppError('err_invalid_credentials');
    }
    db.failedLogins.remove(key);
    await db.saveFailedLogins();
    if (account['status'] != 'active') throw const AppError('err_blocked');

    final now = DateTime.now().toUtc();
    account['last_login_at'] = now.toIso8601String();
    account['last_seen_at'] = now.toIso8601String();
    account['login_count'] = ((account['login_count'] as num?)?.toInt() ?? 0) + 1;
    await db.saveAccounts();

    _sessionId = newUuid();
    db.sessions.add({
      'id': _sessionId,
      'user_id': account['id'],
      'started_at': now.toIso8601String(),
      'last_heartbeat_at': now.toIso8601String(),
      'ended_at': null,
      'end_reason': null,
      'duration_seconds': 0,
      'device': info.device,
      'platform': info.platform,
      'app_version': info.version,
    });
    await db.saveSessions();
    await db.logEvent(account['id'] as String, 'login', device: info.device, platform: info.platform);
    if (account['role'] == 'admin') await db.logAudit(account, 'admin_login', target: account);
    await _sessions.write(account['id'] as String, _sessionId!);
    _setProfile(account);
    _startHeartbeat();
    return profile!;
  }

  Map<String, dynamic>? get _currentSession {
    for (final s in db.sessions.reversed) {
      if (s['id'] == _sessionId) return s;
    }
    return null;
  }

  void _startHeartbeat() {
    _heartbeat?.cancel();
    _lastBeat = DateTime.now();
    _heartbeat = Timer.periodic(const Duration(seconds: 60), (_) => _beat());
  }

  /// Counts study time and re-checks the account (blocked or deleted by an admin on this device).
  Future<void> _beat({bool resumed = false}) async {
    final p = profile;
    if (p == null) return;
    if (online) return _beatOnline(resumed: resumed);
    final account = db.accountById(p.id);
    if (account == null) {
      await logout(reason: 'deleted');
      onForcedLogout?.call('err_no_profile');
      return;
    }
    if (account['status'] != 'active') {
      await logout(reason: 'blocked');
      onForcedLogout?.call('err_blocked');
      return;
    }
    final now = DateTime.now();
    final delta = _lastBeat == null ? 0 : now.difference(_lastBeat!).inSeconds.clamp(0, 120);
    _lastBeat = now;
    account['total_seconds'] = ((account['total_seconds'] as num?)?.toInt() ?? 0) + delta;
    account['last_seen_at'] = now.toUtc().toIso8601String();
    await db.saveAccounts();
    final s = _currentSession;
    if (s != null) {
      s['last_heartbeat_at'] = now.toUtc().toIso8601String();
      s['duration_seconds'] = ((s['duration_seconds'] as num?)?.toInt() ?? 0) + delta;
      await db.saveSessions();
    }
    if (account['role'] != p.role || account['must_change_password'] != p.mustChangePassword ||
        account['permissions'].toString() != p.permissions.toString()) {
      _setProfile(account);
    }
  }

  Future<void> _touchSession({bool resume = false}) async {
    if (online) return;
    final s = _currentSession;
    if (s == null && resume && profile != null) {
      // The session record was trimmed or lost: start a fresh one for tracking.
      final info = await _deviceInfo();
      _sessionId = newUuid();
      final now = DateTime.now().toUtc().toIso8601String();
      db.sessions.add({
        'id': _sessionId,
        'user_id': profile!.id,
        'started_at': now,
        'last_heartbeat_at': now,
        'ended_at': null,
        'end_reason': null,
        'duration_seconds': 0,
        'device': info.device,
        'platform': info.platform,
        'app_version': info.version,
      });
      await db.saveSessions();
      await _sessions.write(profile!.id, _sessionId!);
    }
  }

  Future<void> refreshProfile() async {
    final p = profile;
    if (p == null) return;
    if (online) return _beatOnline();
    final account = db.accountById(p.id);
    if (account != null) _setProfile(account);
  }

  /// App lifecycle: stop counting time in the background. Pausing never logs out.
  Future<void> onPaused() async {
    await _beat();
    _pausedAt = DateTime.now();
    _heartbeat?.cancel();
  }

  Future<void> onResumed() async {
    if (profile == null) return;
    _pausedAt = null;
    _lastBeat = DateTime.now();
    await _beat(resumed: true);
    if (profile != null) _startHeartbeat();
  }

  DateTime? get pausedAt => _pausedAt;

  Future<void> changePassword(String current, String next) async {
    final p = profile;
    if (p == null) throw const AppError('err_UNAUTHENTICATED');
    if (online) {
      final problem = passwordProblem(next);
      if (problem != null) throw AppError(problem);
      final res = await api!.post('auth/change_password', {'current': current, 'next': next});
      await _cacheProfile(res['profile']);
      return;
    }
    final account = db.accountById(p.id);
    if (account == null) throw const AppError('err_no_profile');
    if (!PasswordHasher.verify(current, account['password'] as Map<String, dynamic>?)) {
      throw const AppError('err_CURRENT_PASSWORD_WRONG');
    }
    final problem = passwordProblem(next);
    if (problem != null) throw AppError(problem);
    if (current == next) throw const AppError('err_PASSWORD_SAME');
    account['password'] = PasswordHasher.hash(next);
    account['must_change_password'] = false;
    await db.saveAccounts();
    await db.logEvent(p.id, 'password_changed');
    if (account['role'] == 'admin') await db.logAudit(account, 'admin_password_changed', target: account);
    _setProfile(account);
  }

  Future<void> setLanguage(String lang) async {
    final p = profile;
    if (p == null) return;
    if (online) {
      try {
        await api!.post('auth/set_language', {'lang': lang});
      } catch (_) {} // not important enough to bother the user offline
      return;
    }
    final account = db.accountById(p.id);
    if (account == null) return;
    account['preferred_lang'] = lang;
    await db.saveAccounts();
  }

  Future<void> _endSession(String reason) async {
    final s = _currentSession;
    if (s != null && s['ended_at'] == null) {
      s['ended_at'] = DateTime.now().toUtc().toIso8601String();
      s['end_reason'] = reason;
      await db.saveSessions();
    }
  }

  /// Ends the session on this device. Learning data, bookmarks and question history stay stored.
  Future<void> logout({String reason = 'logout'}) async {
    _heartbeat?.cancel();
    final p = profile;
    if (online) {
      if (reason == 'logout' && api!.token != null) {
        try {
          await api!.post('auth/logout', null, const Duration(seconds: 8));
        } catch (_) {} // the token is forgotten on this device either way
      }
      api!.token = null;
      await store.delete(_profileCacheKey);
      await _sessions.clear();
      _sessionId = null;
      profile = null;
      return;
    }
    await _endSession(reason);
    if (p != null && reason == 'logout') await db.logEvent(p.id, 'logout');
    await _sessions.clear();
    _sessionId = null;
    profile = null;
  }

  void dispose() => _heartbeat?.cancel();

  // ---------------- online ----------------

  Future<void> _cacheProfile(Object? raw) async {
    if (raw is! Map) return;
    final m = Map<String, dynamic>.from(raw)..remove('password');
    await store.write(_profileCacheKey, m);
    _setProfile(m);
  }

  Future<Profile> _loginOnline(String name, String password) async {
    final info = await _deviceInfo();
    final res = await api!.post('auth/login', {
      'username': name,
      'password': password,
      'device': info.device,
      'platform': info.platform,
      'app_version': info.version,
    });
    final token = res['token'] as String;
    api!.token = token;
    _sessionId = res['session_id'] as String;
    final p = Map<String, dynamic>.from(res['profile'] as Map);
    await _sessions.write(p['id'] as String, _sessionId!, token: token);
    await _cacheProfile(p);
    _startHeartbeat();
    return profile!;
  }

  /// Opens with the saved profile even without a connection; the server re-checks the session
  /// in the background (a blocked or deleted account is signed out then).
  Future<Profile?> _restoreOnline(({String userId, String sessionId, String? token}) saved) async {
    if (saved.token == null) {
      await _sessions.clear(); // a session from the offline version: sign in online once
      return null;
    }
    api!.token = saved.token;
    _sessionId = saved.sessionId;
    final cached = await store.read(_profileCacheKey);
    if (cached is Map && cached['id'] == saved.userId) {
      _setProfile(Map<String, dynamic>.from(cached));
      _startHeartbeat();
      unawaited(_beatOnline(resumed: true));
      return profile;
    }
    try {
      final res = await api!.post('auth/me');
      await _cacheProfile(res['profile']);
      _startHeartbeat();
      return profile;
    } catch (e) {
      if (ApiClient.isSignedOut(e)) {
        await logout(reason: 'expired');
        throw AppError(e is AppError ? e.code : 'err_session_expired');
      }
      rethrow;
    }
  }

  Future<void> _beatOnline({bool resumed = false}) async {
    if (profile == null || api?.token == null) return;
    try {
      final res = await api!.post('auth/heartbeat', {'resumed': resumed});
      await _cacheProfile(res['profile']);
    } catch (e) {
      if (ApiClient.isSignedOut(e) && profile != null) {
        final code = e is AppError ? e.code : 'err_session_expired';
        await logout(reason: code == 'err_blocked' ? 'blocked' : 'expired');
        onForcedLogout?.call(code == 'err_UNAUTHENTICATED' ? 'err_session_expired' : code);
      }
      // No connection: try again at the next beat.
    }
  }
}
