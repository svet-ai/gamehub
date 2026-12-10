import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/content_repository.dart';
import '../services/env.dart';
import '../services/local_store.dart';
import '../services/progress_repository.dart';
import '../services/question_history.dart';
import '../services/secure_session_storage.dart';
import '../services/update_service.dart';

/// Application state shared through [AppScope].
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState();

  late final LocalStore store;
  late final ContentRepository content;
  late final AuthService auth;
  SupabaseClient? client;
  ProgressRepository? progress;
  QuestionHistory? history;
  final UpdateService updates = UpdateService();
  bool autoUpdateChecked = false;
  AdminService? admin;

  String lang = 'kk';
  bool ready = false;
  bool syncing = false;
  String? startupError;
  String? forcedLogoutReason;
  List<AppNotification> notifications = [];

  Profile? get profile => auth.profile;
  bool get loggedIn => profile != null;
  int get unreadNotifications => notifications.where((n) => !n.read).length;

  StreamSubscription<AuthState>? _authSub;
  bool _loggingOut = false;

  static const supportedLangs = ['kk', 'ru', 'en'];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString('lang') ?? 'kk';
    store = await LocalStore.open();
    if (Env.isConfigured) {
      // Persistent login: the session is kept in secure storage and the access token is refreshed
      // automatically, so closing or updating the app never logs the user out.
      await Supabase.initialize(
        url: Env.supabaseUrl,
        publishableKey: Env.supabaseAnonKey,
        authOptions: FlutterAuthClientOptions(
          autoRefreshToken: true,
          localStorage: SecureSessionStorage(persistSessionKey: SecureSessionStorage.defaultKeyFor(Env.supabaseUrl)),
        ),
      );
      client = Supabase.instance.client;
    }
    content = ContentRepository(store: store, client: client);
    await content.init();
    auth = AuthService(store: store, client: client)
      ..onForcedLogout = (reason) {
        forcedLogoutReason = reason;
        progress = null;
        history = null;
        admin = null;
        notifyListeners();
      }
      ..onProfileChanged = (_) => notifyListeners();
    WidgetsBinding.instance.addObserver(this);
    // A session revoked on the server (blocked user, password reset, refresh token invalidated)
    // ends the login here too. Closing or pausing the app never does.
    _authSub = client?.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedOut && loggedIn && !_loggingOut && !auth.signingOut) {
        unawaited(auth.logout(reason: 'revoked').then((_) {
          forcedLogoutReason ??= 'err_session_expired';
          progress = null;
          history = null;
          admin = null;
          notifyListeners();
        }));
      }
    }, onError: (_) {});
    try {
      final p = await auth.restore();
      if (p != null) await _afterLogin();
    } on AppError catch (e) {
      forcedLogoutReason = e.code;
    }
    ready = true;
    notifyListeners();
  }

  Future<void> setLang(String value) async {
    if (!supportedLangs.contains(value)) return;
    lang = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', value);
    notifyListeners();
    if (loggedIn) unawaited(auth.setLanguage(value));
  }

  Future<void> login(String username, String password) async {
    forcedLogoutReason = null;
    await auth.login(username, password);
    await _afterLogin();
    notifyListeners();
  }

  Future<void> _afterLogin() async {
    final p = profile!;
    progress = ProgressRepository(store: store, userId: p.id, client: client);
    await progress!.load();
    history = QuestionHistory(store: store, userId: p.id, client: client);
    await history!.load();
    admin = (p.isAdmin && client != null) ? AdminService(client!) : null;
    notifyListeners();
    unawaited(syncAll());
  }

  /// Background refresh: results, bookmarks, lessons, question banks for the current language.
  Future<void> syncAll({bool forceBank = false}) async {
    if (client == null || syncing || profile == null || profile!.mustChangePassword) return;
    syncing = true;
    notifyListeners();
    try {
      await progress?.sync();
      await history?.sync();
      await loadNotifications();
      try {
        await content.refreshLessons();
      } catch (_) {}
      for (final s in content.subjects) {
        try {
          await content.refreshSubject(s.id, lang, force: forceBank);
        } catch (_) {}
      }
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> changePassword(String current, String next) async {
    await auth.changePassword(current, next);
    if (profile != null) {
      admin = (profile!.isAdmin && client != null) ? AdminService(client!) : null;
    }
    notifyListeners();
    unawaited(syncAll());
  }

  /// Manual logout. Ends the session on the server and on this device only: results, bookmarks,
  /// mistakes and question history stay saved (locally and in the cloud) for the next login.
  Future<void> logout() async {
    _loggingOut = true;
    await history?.save();
    await auth.logout();
    _loggingOut = false;
    history = null;
    progress = null;
    admin = null;
    notifications = [];
    notifyListeners();
  }

  /// Question rotation: remember that [q] was shown to this user.
  void markSeen(Question q) => history?.markSeen(q);

  Future<void> flushHistory() async {
    await history?.save();
    unawaited(history?.sync());
  }

  /// Rebuild listeners after an in-place change (bookmark toggles, resolved mistakes).
  void refresh() => notifyListeners();

  Future<void> recordAttempt(Attempt attempt) async {
    await progress?.addAttempt(attempt);
    notifyListeners();
  }

  Future<void> loadNotifications() async {
    final c = client;
    final p = profile;
    if (c == null || p == null) return;
    try {
      final rows = await c.from('notifications').select().order('created_at', ascending: false).limit(100);
      final reads = await c.from('notification_reads').select('notification_id').eq('user_id', p.id);
      final readIds = reads.map((r) => r['notification_id'] as String).toSet();
      notifications = rows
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
      await store.write('notifications_${p.id}', rows);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markNotificationsRead() async {
    final c = client;
    final p = profile;
    if (c == null || p == null) return;
    final unread = notifications.where((n) => !n.read).toList();
    if (unread.isEmpty) return;
    try {
      await c.from('notification_reads').upsert(
          unread.map((n) => {'user_id': p.id, 'notification_id': n.id}).toList());
      notifications = notifications
          .map((n) => AppNotification(
                id: n.id,
                title: n.title,
                body: n.body,
                kind: n.kind,
                createdAt: n.createdAt,
                read: true,
                personal: n.personal,
              ))
          .toList();
      notifyListeners();
    } catch (_) {}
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
    _authSub?.cancel();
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
