// Integration test of the online version: the real PHP API with a MariaDB/MySQL test database,
// and two copies of the app (an "Android" one with file storage and a "website" one with memory
// storage) signed in to the same account.
//
// Runs only when TEST_DB_PASSWORD is set (CI and server/tests/README.md describe the setup):
//   TEST_DB_PASSWORD=... flutter test test/online_sync_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elanplair_up/models/models.dart';
import 'package:elanplair_up/services/api_client.dart';
import 'package:elanplair_up/services/auth_service.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:elanplair_up/services/secure_session_storage.dart';
import 'package:elanplair_up/state/app_state.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Each simulated device has its own secure storage.
class MemorySessionStorage extends SecureSessionStorage {
  ({String userId, String sessionId, String? token})? value;
  @override
  Future<({String userId, String sessionId, String? token})?> read() async => value;
  @override
  Future<void> write(String userId, String sessionId, {String? token}) async =>
      value = (userId: userId, sessionId: sessionId, token: token);
  @override
  Future<void> clear() async => value = null;
}

Attempt attempt(String id, int points, {TestMode mode = TestMode.simulation}) {
  final at = DateTime.now();
  return Attempt(
    id: id,
    mode: mode,
    lang: 'kk',
    subjectIds: const ['physics'],
    startedAt: at.subtract(const Duration(minutes: 10)),
    finishedAt: at,
    durationSeconds: 600,
    answers: [
      AnswerRecord(
        questionId: 'q-$id',
        subjectId: 'physics',
        selected: const [0],
        isCorrect: points > 0,
        points: points,
        maxPoints: 1,
        timeSeconds: 7,
      ),
    ],
  );
}

void main() {
  final dbPassword = Platform.environment['TEST_DB_PASSWORD'];
  final skip = dbPassword == null ? 'set TEST_DB_PASSWORD to run the online integration test' : null;
  const port = 18123;
  final apiBase = Uri.parse('http://127.0.0.1:$port/api/');
  Process? server;

  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    if (skip != null) return;
    HttpOverrides.global = null; // real HTTP to the local test server
    server = await Process.start(
      'php',
      ['server/tests/serve_for_app_tests.php', '$port'],
      environment: {'TEST_DB_PASSWORD': dbPassword!},
    );
    final ready = Completer<void>();
    server!.stdout.transform(utf8.decoder).listen((l) {
      if (l.contains('READY') && !ready.isCompleted) ready.complete();
    });
    server!.stderr.transform(utf8.decoder).listen((l) => stderr.write(l));
    await ready.future.timeout(const Duration(minutes: 3));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });

  tearDownAll(() => server?.kill());

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<AppState> device(LocalStore store, MemorySessionStorage session, {Uri? base}) async {
    final s = AppState();
    await s.init(localStore: store, apiClient: ApiClient(base ?? apiBase), sessionStorage: session);
    return s;
  }

  Future<LocalStore> fileStore(String name) async => LocalStore.at(await Directory.systemTemp.createTemp(name));

  test(
    'same account on Android and the website, shared results, admin control, offline work',
    () async {
      // ---- the administrator from the deployment secrets must change the first password ----
      final adminDevice = await device(LocalStore.memory(), MemorySessionStorage());
      expect(adminDevice.needsSetup, isFalse);
      await adminDevice.login('Head_Admin', 'first1');
      expect(adminDevice.profile!.mustChangePassword, isTrue);
      expect(adminDevice.admin, isNull);
      await adminDevice.changePassword('first1', 'Admin2026safe');
      final admin = adminDevice.admin!;
      expect(admin.online, isTrue);
      final created = await admin.createUser(username: 'aru', password: 'Temp2026pass', fullName: 'Aru Test');
      expect((await admin.users()).map((u) => u['username']), contains('aru'));

      // ---- Android: first login, forced password change, a test result and a bookmark ----
      final androidSession = MemorySessionStorage();
      final androidStore = await fileStore('elan_android');
      final android = await device(androidStore, androidSession);
      await android.login('aru', 'Temp2026pass');
      expect(android.profile!.mustChangePassword, isTrue);
      await android.changePassword('Temp2026pass', 'Aru2026pass');
      await android.recordAttempt(attempt('a-1', 1));
      await android.progress!.toggleBookmark('q-bookmarked');
      await android.sync!.syncNow();
      expect(android.sync!.pending, 0);
      expect(android.sync!.lastError, isNull);

      // ---- website: same account, sees the Android data ----
      final web = await device(LocalStore.memory(), MemorySessionStorage());
      await web.login('aru', 'Aru2026pass');
      await web.sync!.syncNow();
      expect(web.profile!.id, android.profile!.id);
      expect(web.progress!.attempts.map((a) => a.id), ['a-1']);
      expect(web.progress!.isBookmarked('q-bookmarked'), isTrue);

      // ---- both add a result before syncing: nothing is lost ----
      await web.recordAttempt(attempt('w-1', 1));
      await android.recordAttempt(attempt('a-2', 0));
      await web.sync!.syncNow();
      await android.sync!.syncNow();
      await web.sync!.syncNow();
      expect(android.progress!.attempts.map((a) => a.id).toSet(), {'a-1', 'a-2', 'w-1'});
      expect(web.progress!.attempts.map((a) => a.id).toSet(), {'a-1', 'a-2', 'w-1'});

      // ---- removing a bookmark on the website reaches Android ----
      await web.progress!.toggleBookmark('q-bookmarked');
      await web.sync!.syncNow();
      await android.sync!.syncNow();
      expect(android.progress!.isBookmarked('q-bookmarked'), isFalse);

      // ---- study notes and the leaderboard ----
      await android.study!.saveNote(subjectId: 'physics', title: 'Newton', body: 'F = ma');
      await android.sync!.syncNow();
      await web.sync!.syncNow();
      expect(web.study!.notes.map((n) => n['title']), contains('Newton'));
      final board = await web.leaderboard();
      expect(board.first['username'], 'aru');
      expect(board.first['is_me'], isTrue);

      // ---- the administrator sees the results and sends an announcement ----
      await admin.refresh(force: true);
      final row = (await admin.users()).firstWhere((u) => u['username'] == 'aru');
      expect(row['tests_completed'], 3);
      final detail = await admin.userDetail(created['id'] as String);
      expect((detail['learning'] as Map)['tests'], 3);
      await admin.sendNotification(
        title: {'kk': 'Хабарландыру', 'ru': 'Объявление', 'en': 'Notice'},
        body: {'kk': 'Сәлем', 'ru': 'Привет', 'en': 'Hello'},
      );
      await android.loadNotifications();
      expect(android.unreadNotifications, 1);
      await android.markNotificationsRead();
      await web.loadNotifications();
      expect(web.unreadNotifications, 0);

      // ---- no connection: the app opens with the saved session and keeps the work for later ----
      final offline = await device(androidStore, androidSession, base: Uri.parse('http://127.0.0.1:1/api/'));
      expect(offline.loggedIn, isTrue);
      expect(offline.progress!.attempts.length, 3);
      await offline.recordAttempt(attempt('off-1', 1));
      await offline.sync!.syncNow();
      expect(offline.sync!.pending, greaterThan(0));
      expect(offline.sync!.lastError?.code, 'err_network');
      offline.dispose();
      // Back online on the same device: the waiting result is uploaded.
      final back = await device(androidStore, androidSession);
      await back.sync!.syncNow();
      expect(back.sync!.pending, 0);
      await web.sync!.syncNow();
      expect(web.progress!.attempts.map((a) => a.id), contains('off-1'));

      // ---- a student cannot reach administrator functions ----
      expect(back.admin, isNull);
      await expectLater(
        back.api!.post('admin/snapshot'),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'err_ADMIN_ONLY')),
      );

      // ---- blocking signs the student out on every device ----
      String? forced;
      back.auth.onForcedLogout = (r) => forced = r;
      await admin.setBlocked(created['id'] as String, true);
      await back.auth.refreshProfile();
      expect(forced, 'err_blocked');
      expect(back.auth.profile, isNull);

      for (final s in [adminDevice, android, web, back]) {
        s.dispose();
      }
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'moving a device from the offline version: accounts and results are uploaded',
    () async {
      // The offline version on this device: an administrator and a student with a result.
      final store = await fileStore('elan_old_device');
      final old = AppState();
      await old.init(localStore: store, sessionStorage: MemorySessionStorage());
      await old.setupAdmin('Old_Admin', 'OldAdmin2025');
      await old.admin!.createUser(username: 'old_kid', password: 'OldKid2025x');
      await old.logout();
      await old.login('old_kid', 'OldKid2025x');
      await old.changePassword('OldKid2025x', 'OldKid2025y');
      await old.recordAttempt(attempt('old-attempt', 1));
      await old.logout();
      old.dispose();

      // The same device after updating to the online version.
      final updated = await device(store, MemorySessionStorage());
      await updated.login('Head_Admin', 'Admin2026safe');
      expect(updated.offlineAccountsToUpload, 2);
      final result = await updated.uploadOfflineData();
      expect(result['added'], 2);
      expect(updated.offlineAccountsToUpload, 0);
      await updated.logout();

      // The student signs in online with the old password; the old result is there.
      await updated.login('old_kid', 'OldKid2025y');
      await updated.sync!.syncNow();
      expect(updated.progress!.attempts.map((a) => a.id), contains('old-attempt'));

      // And on any other device too.
      final other = await device(LocalStore.memory(), MemorySessionStorage());
      await other.login('old_kid', 'OldKid2025y');
      await other.sync!.syncNow();
      expect(other.progress!.attempts.map((a) => a.id), contains('old-attempt'));
      updated.dispose();
      other.dispose();
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
