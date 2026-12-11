import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/account_requests.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/content_repository.dart';
import '../services/local_db.dart';
import '../services/local_store.dart';
import '../services/progress_repository.dart';
import '../services/question_history.dart';
import '../services/study_repository.dart';
import '../services/update_service.dart';

/// Application state shared through [AppScope]. Everything runs on the device: there is no
/// external backend.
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

  String lang = 'kk';
  bool ready = false;
  String? startupError;
  String? forcedLogoutReason;
  List<AppNotification> notifications = [];

  Profile? get profile => auth.profile;
  bool get loggedIn => profile != null;
  bool get needsSetup => !db.hasAccounts;
  int get unreadNotifications => notifications.where((n) => !n.read).length;

  static const supportedLangs = ['kk', 'ru', 'en'];

  Future<void> init({LocalStore? localStore}) async {
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString('lang') ?? 'kk';
    store = localStore ?? await LocalStore.open();
    db = LocalDb(store);
    await db.load();
    requests = AccountRequests(db);
    content = ContentRepository(store: store);
    await content.init();
    auth = AuthService(store: store, db: db)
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
    progress = null;
    history = null;
    study = null;
    admin = null;
    notifications = [];
  }

  void _updateAdmin() {
    final p = profile;
    admin = (p != null && p.isAdmin && !p.mustChangePassword)
        ? (admin ?? AdminService(db: db, store: store, content: content, currentUserId: () => profile?.id ?? ''))
        : null;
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
    await _afterLogin();
    notifyListeners();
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
    await loadNotifications();
    notifyListeners();
  }

  /// Reloads the signed-in user's data from the device (pull-to-refresh).
  Future<void> syncAll() async {
    if (profile == null) return;
    await auth.refreshProfile();
    await progress?.load();
    await study?.load();
    await loadNotifications();
    notifyListeners();
  }

  Future<void> changePassword(String current, String next) async {
    await auth.changePassword(current, next);
    _updateAdmin();
    notifyListeners();
  }

  /// Manual logout. Ends the session on this device only: results, bookmarks, mistakes and
  /// question history stay saved for the next login.
  Future<void> logout() async {
    await history?.save();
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
    if (p != null) await db.logEvent(p.id, 'test_${attempt.mode.name}');
    notifyListeners();
  }

  /// Leaderboard of the accounts on this device.
  Future<List<Map<String, dynamic>>> leaderboard() => AdminService.leaderboard(db, store, profile?.id);

  Future<void> loadNotifications() async {
    final p = profile;
    if (p == null) return;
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
