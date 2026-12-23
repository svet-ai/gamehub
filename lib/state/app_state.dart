import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/account_requests.dart';
import '../services/admin_service.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/content_repository.dart';
import '../services/local_db.dart';
import '../services/local_store.dart';
import '../services/password_hasher.dart';
import '../services/progress_repository.dart';
import '../services/question_history.dart';
import '../services/secure_session_storage.dart';
import '../services/study_repository.dart';
import '../services/sync_service.dart';
import '../services/update_service.dart';

/// Application state shared through [AppScope].
///
/// With an API address (see [ApiConfig]) accounts and learning data live in the shared online
/// database, used by both the Android app and the website; the device keeps a copy so the app
/// also works without a connection. Without one, everything runs on the device as before.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState();

  late final LocalStore store;
  late final LocalDb db;
  late final ContentRepository content;
  late final AuthService auth;
  ProgressRepository? progress;
  QuestionHistory? history;
  StudyRepository? study;
  late final AccountRequests requests;
  final UpdateService updates = UpdateService();
  bool autoUpdateChecked = false;
  AdminService? admin;
  ApiClient? api;
  SyncService? sync;
  bool get online => api != null;

  String lang = 'kk';
  bool ready = false;
  String? startupError;
  String? forcedLogoutReason;
  List<AppNotification> notifications = [];

  Profile? get profile => auth.profile;
  bool get loggedIn => profile != null;
  bool get needsSetup => !online && !db.hasAccounts;
  int get unreadNotifications => notifications.where((n) => !n.read).length;

  static const supportedLangs = ['kk', 'ru', 'en'];

  Future<void> init({LocalStore? localStore, ApiClient? apiClient, SecureSessionStorage? sessionStorage}) async {
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString('lang') ?? 'kk';
    store = localStore ?? await LocalStore.open();
    final base = ApiConfig.resolve();
    api = apiClient ?? (base == null ? null : ApiClient(base));
    db = LocalDb(store);
    await db.load();
    requests = AccountRequests(db, api: api);
    content = ContentRepository(store: store);
    await content.init();
    auth = AuthService(store: store, db: db, api: api, sessionStorage: sessionStorage)
      ..onForcedLogout = (reason) {
        forcedLogoutReason = reason;
        _clearUser();
        notifyListeners();
      }
      ..onProfileChanged = (_) {
        _updateAdmin();
        notifyListeners();
      };
    WidgetsBinding.instance.addObserver(this);
    try {
      final p = await auth.restore();
      if (p != null) await _afterLogin();
    } on AppError catch (e) {
      forcedLogoutReason = e.code;
    }
    ready = true;
    notifyListeners();
  }

  void _clearUser() {
    sync?.dispose();
    sync = null;
    progress = null;
    history = null;
    study = null;
    admin = null;
    notifications = [];
  }

  void _updateAdmin() {
    final p = profile;
    admin = (p != null && p.isAdmin && !p.mustChangePassword) ? (admin ?? _newAdmin()) : null;
  }

  AdminService _newAdmin() {
    if (!online) return AdminService(db: db, store: store, content: content, currentUserId: () => profile?.id ?? '');
    // Online: an in-memory copy of the shared database, filled by AdminService.refresh().
    final mirror = LocalStore.memory();
    return AdminService(
      db: LocalDb(mirror),
      store: mirror,
      content: content,
      currentUserId: () => profile?.id ?? '',
      api: api,
      onQuestionsChanged: () async {
        await sync?.pullQuestions();
        notifyListeners();
      },
    );
  }

  /// Administrator tool for the move to the online version: this device's accounts and
  /// learning data from the offline version (password hashes only), ready for upload.
  Future<Map<String, dynamic>?> offlineBackup() async {
    if (!db.hasAccounts) return null;
    final learning = <String, dynamic>{};
    for (final a in db.accounts) {
      final id = a['id'] as String;
      final data = <String, dynamic>{};
      for (final key in AdminService.learningKeys(id)) {
        final v = await store.read(key);
        if (v != null) data[key.substring(0, key.length - id.length - 1)] = v;
      }
      learning[id] = data;
    }
    return {
      'format': AdminService.backupFormat,
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'accounts': [for (final a in db.accounts) Map<String, dynamic>.from(a)],
      'learning': learning,
    };
  }

  /// Number of accounts from the offline version on this device that are not uploaded yet.
  int get offlineAccountsToUpload => online ? db.accounts.where((a) => a['uploaded_at'] == null).length : 0;

  Future<Map<String, dynamic>> uploadOfflineData() async {
    final a = admin;
    final backup = await offlineBackup();
    if (a == null || backup == null) throw const AppError('err_ADMIN_ONLY');
    final result = await a.importData(backup);
    final now = DateTime.now().toUtc().toIso8601String();
    for (final acc in db.accounts) {
      acc['uploaded_at'] ??= now;
    }
    await db.saveAccounts();
    notifyListeners();
    return result;
  }

  Future<void> setLang(String value) async {
    if (!supportedLangs.contains(value)) return;
    lang = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', value);
    notifyListeners();
    if (loggedIn) unawaited(auth.setLanguage(value));
  }

  /// First start: create the administrator account on this device.
  Future<void> setupAdmin(String username, String password) async {
    forcedLogoutReason = null;
    await auth.setupAdmin(username, password);
    await _afterLogin();
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    forcedLogoutReason = null;
    await auth.login(username, password);
    if (online) await _adoptOfflineData(username, password);
    await _afterLogin();
    notifyListeners();
  }

  /// Online login on a device that was used with the offline version: if this device has an
  /// offline account with the same username and password (so it is the same person), its
  /// results, bookmarks and notes are uploaded to the online account and merged there.
  Future<void> _adoptOfflineData(String username, String password) async {
    final p = profile;
    final old = db.accountByUsername(username);
    if (p == null || old == null || old['adopted_by'] != null) return;
    if (!PasswordHasher.verify(password, old['password'] as Map<String, dynamic>?)) return;
    final oldId = old['id'] as String;
    if (oldId != p.id) {
      for (final kind in SyncService.kinds) {
        final data = await store.read('${kind}_$oldId');
        if (data != null && await store.read('${kind}_${p.id}') == null) await store.writeRaw('${kind}_${p.id}', data);
      }
      // The sync uploads them as "changed on this device" and the server merges.
      await store.delete('sync_state_${p.id}');
    }
    old['adopted_by'] = p.id;
    await db.saveAccounts();
  }

  Future<void> _afterLogin() async {
    final p = profile!;
    progress = ProgressRepository(store: store, userId: p.id);
    await progress!.load();
    history = QuestionHistory(store: store, userId: p.id);
    await history!.load();
    study = StudyRepository(store: store, userId: p.id);
    await study!.load();
    _updateAdmin();
    _startSync();
    await loadNotifications();
    notifyListeners();
  }

  /// Online: starts syncing the learning data (not before a temporary password is changed,
  /// because the server allows nothing else until then).
  void _startSync() {
    final p = profile;
    if (!online || p == null || p.mustChangePassword) return;
    if (sync != null && sync!.userId == p.id) return;
    sync?.dispose();
    sync = SyncService(api: api!, store: store, content: content, userId: p.id, onRemoteChange: _reloadLearning);
    unawaited(sync!.start().then((_) => notifyListeners()));
  }

  /// Data from the server was written to the device: reload what the screens show.
  Future<void> _reloadLearning() async {
    await progress?.load();
    await history?.load();
    await study?.load();
    notifyListeners();
  }

  /// Reloads the signed-in user's data from the device (pull-to-refresh).
  Future<void> syncAll() async {
    if (profile == null) return;
    await auth.refreshProfile();
    if (profile == null) return;
    await sync?.syncNow();
    await progress?.load();
    await study?.load();
    await loadNotifications();
    notifyListeners();
  }

  Future<void> changePassword(String current, String next) async {
    await auth.changePassword(current, next);
    _updateAdmin();
    _startSync();
    notifyListeners();
  }

  /// Manual logout. Ends the session on this device only: results, bookmarks, mistakes and
  /// question history stay saved for the next login.
  Future<void> logout() async {
    await history?.save();
    try {
      await sync?.syncNow().timeout(const Duration(seconds: 8)); // upload the last changes if possible
    } catch (_) {} // anything not uploaded stays on the device and goes up at the next login
    await auth.logout();
    _clearUser();
    notifyListeners();
  }

  /// Question rotation: remember that [q] was shown to this user.
  void markSeen(Question q) => history?.markSeen(q);

  Future<void> flushHistory() async => history?.save();

  /// Rebuild listeners after an in-place change (bookmark toggles, resolved mistakes).
  void refresh() => notifyListeners();

  Future<void> recordAttempt(Attempt attempt) async {
    await progress?.addAttempt(attempt);
    final p = profile;
    if (p != null && !online) await db.logEvent(p.id, 'test_${attempt.mode.name}');
    notifyListeners();
  }

  /// Leaderboard: all students online, the accounts on this device offline.
  Future<List<Map<String, dynamic>>> leaderboard() async {
    if (!online) return AdminService.leaderboard(db, store, profile?.id);
    final res = await api!.post('leaderboard');
    return [for (final r in (res['rows'] as List? ?? const [])) Map<String, dynamic>.from(r as Map)];
  }

  Future<void> loadNotifications() async {
    final p = profile;
    if (p == null) return;
    if (online) {
      Object? rows;
      try {
        rows = (await api!.post('notifications/list'))['notifications'];
        await store.writeRaw('notifications_${p.id}', rows);
      } catch (_) {
        rows = await store.read('notifications_${p.id}'); // offline: last known list
      }
      notifications = [
        if (rows is List)
          for (final r in rows.whereType<Map>())
            AppNotification(
              id: r['id'] as String,
              title: Map<String, dynamic>.from(r['title'] as Map),
              body: Map<String, dynamic>.from(r['body'] as Map),
              kind: r['kind'] as String? ?? 'info',
              createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
              read: r['read'] == true,
              personal: r['target_user_id'] != null,
            ),
      ];
      notifyListeners();
      return;
    }
    final readIds = (db.notificationReads[p.id] ?? const <String>[]).toSet();
    notifications = db.notifications
        .where((r) => r['target_user_id'] == null || r['target_user_id'] == p.id)
        .take(100)
        .map((r) => AppNotification(
              id: r['id'] as String,
              title: Map<String, dynamic>.from(r['title'] as Map),
              body: Map<String, dynamic>.from(r['body'] as Map),
              kind: r['kind'] as String? ?? 'info',
              createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
              read: readIds.contains(r['id']),
              personal: r['target_user_id'] != null,
            ))
        .toList();
    notifyListeners();
  }

  Future<void> markNotificationsRead() async {
    final p = profile;
    if (p == null) return;
    final unread = notifications.where((n) => !n.read).toList();
    if (unread.isEmpty) return;
    if (online) {
      try {
        await api!.post('notifications/read', {'ids': unread.map((n) => n.id).toList()});
      } catch (_) {
        return; // stays unread until the next try
      }
      await loadNotifications();
      return;
    }
    db.notificationReads[p.id] = {...?db.notificationReads[p.id], ...unread.map((n) => n.id)}.toList();
    await db.saveNotifications();
    await loadNotifications();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!loggedIn) return;
    if (state == AppLifecycleState.paused) {
      unawaited(history?.save());
      unawaited(auth.onPaused());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(auth.onResumed().then((_) => syncAll()));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    sync?.dispose();
    auth.dispose();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
