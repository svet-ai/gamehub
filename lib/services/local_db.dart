import 'dart:async';

import '../logic/exam_engine.dart' show newUuid;
import 'local_store.dart';

/// On-device database for accounts, sessions, login history, the admin audit log and
/// notifications. Everything lives in the app's private storage (JSON files) and survives
/// restarts and APK updates. There is no external backend.
class LocalDb {
  LocalDb(this.store);

  final LocalStore store;

  List<Map<String, dynamic>> accounts = [];
  List<Map<String, dynamic>> sessions = [];
  List<Map<String, dynamic>> authEvents = [];
  List<Map<String, dynamic>> audit = [];
  List<Map<String, dynamic>> notifications = [];
  Map<String, List<String>> notificationReads = {};
  Map<String, Map<String, dynamic>> failedLogins = {};

  /// Account requests submitted from the login screen on this device.
  List<Map<String, dynamic>> requests = [];

  static const _maxLog = 5000;

  Future<void> load() async {
    List<Map<String, dynamic>> list(Object? v) =>
        v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];
    accounts = list(await store.read('db_accounts'));
    sessions = list(await store.read('db_sessions'));
    authEvents = list(await store.read('db_auth_events'));
    audit = list(await store.read('db_audit'));
    notifications = list(await store.read('db_notifications'));
    requests = list(await store.read('db_requests'));
    final reads = await store.read('db_notification_reads');
    notificationReads = reads is Map
        ? reads.map((k, v) => MapEntry(k.toString(), (v as List).map((e) => e.toString()).toList()))
        : {};
    final failed = await store.read('db_failed_logins');
    failedLogins = failed is Map ? failed.map((k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map))) : {};
  }

  Future<void> saveAccounts() => store.write('db_accounts', accounts);
  Future<void> saveSessions() => store.write('db_sessions', _trim(sessions));
  Future<void> saveAuthEvents() => store.write('db_auth_events', _trim(authEvents));
  Future<void> saveAudit() => store.write('db_audit', _trim(audit));
  Future<void> saveNotifications() async {
    await store.write('db_notifications', notifications);
    await store.write('db_notification_reads', notificationReads);
  }

  Future<void> saveRequests() => store.write('db_requests', requests);

  Future<void> saveFailedLogins() => store.write('db_failed_logins', failedLogins);

  List<Map<String, dynamic>> _trim(List<Map<String, dynamic>> l) =>
      l.length > _maxLog ? l.sublist(l.length - _maxLog) : l;

  bool get hasAccounts => accounts.isNotEmpty;

  Map<String, dynamic>? accountById(String id) {
    for (final a in accounts) {
      if (a['id'] == id) return a;
    }
    return null;
  }

  Map<String, dynamic>? accountByUsername(String username) {
    final u = username.trim().toLowerCase();
    for (final a in accounts) {
      if ((a['username'] as String).toLowerCase() == u) return a;
    }
    return null;
  }

  /// Public profile fields (never the password hash).
  static Map<String, dynamic> publicProfile(Map<String, dynamic> a) => Map<String, dynamic>.from(a)..remove('password');

  Future<void> logEvent(String userId, String event, {String device = '', String platform = ''}) async {
    authEvents.add({
      'user_id': userId,
      'event': event,
      'at': DateTime.now().toUtc().toIso8601String(),
      'device': device,
      'platform': platform,
    });
    await saveAuthEvents();
  }

  Future<void> logAudit(Map<String, dynamic>? admin, String action,
      {Map<String, dynamic>? target, Map<String, dynamic> details = const {}}) async {
    audit.add({
      'id': newUuid(),
      'at': DateTime.now().toUtc().toIso8601String(),
      'admin_id': admin?['id'],
      'admin_username': admin?['username'],
      'action': action,
      'target_user_id': target?['id'],
      'target_username': target?['username'],
      'details': details,
    });
    await saveAudit();
  }
}
