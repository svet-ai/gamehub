import 'dart:io';

import 'package:elanplair_up/models/models.dart';
import 'package:elanplair_up/services/admin_service.dart';
import 'package:elanplair_up/services/auth_service.dart';
import 'package:elanplair_up/services/content_repository.dart';
import 'package:elanplair_up/services/local_db.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:elanplair_up/services/password_hasher.dart';
import 'package:elanplair_up/services/progress_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStore store;
  late LocalDb db;
  late ContentRepository content;
  late AuthService auth;

  Future<AuthService> newAuth() async {
    final d = LocalDb(store);
    await d.load();
    db = d;
    return AuthService(store: store, db: d);
  }

  AdminService adminFor(String Function() uid) => AdminService(db: db, store: store, content: content, currentUserId: uid);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    store = LocalStore.at(await Directory.systemTemp.createTemp('elanplair_local'));
    content = ContentRepository(store: store, loadAsset: (p) => File(p).readAsString());
    await content.init();
    auth = await newAuth();
  });

  test('passwords are stored only as PBKDF2 hashes', () {
    final h = PasswordHasher.hash('Secret123', iterations: 1000);
    expect(h.toString(), isNot(contains('Secret123')));
    expect(PasswordHasher.verify('Secret123', h), isTrue);
    expect(PasswordHasher.verify('secret123', h), isFalse);
  });

  test('first start creates the administrator; a second setup is refused', () async {
    expect(auth.needsSetup, isTrue);
    final p = await auth.setupAdmin('Head_Admin', 'Strong2026');
    expect(p.isAdmin, isTrue);
    expect(p.mustChangePassword, isFalse);
    expect(auth.needsSetup, isFalse);
    expect(() => auth.setupAdmin('Other', 'Strong2026'), throwsA(isA<AppError>()));
    expect(db.accounts.single.toString(), isNot(contains('Strong2026')));
  });

  test('login persists across app restarts until manual logout', () async {
    await auth.setupAdmin('Head_Admin', 'Strong2026');
    auth.dispose();
    final reopened = await newAuth(); // app closed and opened again
    final restored = await reopened.restore();
    expect(restored?.username, 'Head_Admin');
    await reopened.logout();
    reopened.dispose();
    final again = await newAuth();
    expect(await again.restore(), isNull);
    expect(db.authEvents.map((e) => e['event']), containsAll(['login', 'logout']));
  });

  test('admin creates a student; the student must change the temporary password and has no admin powers', () async {
    final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
    final svc = adminFor(() => admin.id);
    await svc.createUser(username: 'aruzhan', password: 'Temp12345', fullName: 'Aruzhan');
    expect(() => svc.createUser(username: 'ARUZHAN', password: 'Temp12345'), throwsA(isA<AppError>()));
    await auth.logout();

    final student = await auth.login('aruzhan', 'Temp12345');
    expect(student.mustChangePassword, isTrue);
    await auth.changePassword('Temp12345', 'MyNewPass1');
    expect(auth.profile!.mustChangePassword, isFalse);
    final asStudent = adminFor(() => student.id);
    expect(() => asStudent.users(), throwsA(predicate((e) => e is AppError && e.code == 'err_ADMIN_ONLY')));
    expect(() => asStudent.createUser(username: 'hacker', password: 'Hack12345', role: 'admin'),
        throwsA(isA<AppError>()));
  });

  test('wrong passwords lock the username for a while', () async {
    await auth.setupAdmin('Head_Admin', 'Strong2026');
    await auth.logout();
    for (var i = 0; i < AuthService.maxFailedAttempts; i++) {
      await expectLater(auth.login('Head_Admin', 'wrong'), throwsA(isA<AppError>()));
    }
    await expectLater(
        auth.login('Head_Admin', 'Strong2026'), throwsA(predicate((e) => e is AppError && e.code == 'err_LOCKED_OUT')));
  });

  test('blocking ends the session; the last admin is protected', () async {
    final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
    final svc = adminFor(() => admin.id);
    final created = await svc.createUser(username: 'student1', password: 'Temp12345');
    expect(() => svc.setBlocked(admin.id, true), throwsA(isA<AppError>()));
    await svc.setBlocked(created['id'] as String, true);
    await auth.logout();
    await expectLater(auth.login('student1', 'Temp12345'), throwsA(predicate((e) => e is AppError && e.code == 'err_blocked')));
    final actions = (await svc.audit()).map((r) => r['action']);
    expect(actions, containsAll(['bootstrap_admin', 'account_created', 'account_blocked']));
  });

  test('logout keeps results; analytics and leaderboard read local data', () async {
    final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
    final progress = ProgressRepository(store: store, userId: admin.id);
    await progress.load();
    await progress.addAttempt(Attempt(
      id: 'a1',
      mode: TestMode.simulation,
      lang: 'kk',
      subjectIds: const ['physics'],
      startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      finishedAt: DateTime.now(),
      durationSeconds: 300,
      answers: const [
        AnswerRecord(questionId: 'q', subjectId: 'physics', selected: [0], isCorrect: true, points: 1, maxPoints: 1, timeSeconds: 10),
      ],
    ));
    await auth.logout();
    await auth.login('Head_Admin', 'Strong2026');
    final again = ProgressRepository(store: store, userId: admin.id);
    await again.load();
    expect(again.attempts.single.id, 'a1');
    final overview = await adminFor(() => admin.id).overview();
    expect(overview['tests_total'], 1);
    expect(overview['questions_total'], greaterThan(500));
    final board = await AdminService.leaderboard(db, store, admin.id);
    expect(board.single['rank'], 1);
    expect(board.single['is_me'], isTrue);
  });

  test('question import validates, detects duplicates and adds to the local bank', () async {
    final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
    final svc = adminFor(() => admin.id);
    final existing = (await content.allQuestions('physics')).first;
    final items = [
      {
        'subject_id': 'physics', 'lang': 'en', 'difficulty': 'advanced', 'kind': 'single',
        'text': 'Which planet is known as the Red Planet?', 'options': ['Mars', 'Venus', 'Jupiter', 'Mercury'],
        'correct': [0], 'explanation': 'Iron oxide dust gives Mars its red colour.',
      },
      {
        'subject_id': 'physics', 'lang': 'en', 'difficulty': 'advanced', 'kind': 'single',
        'text': 'which planet is known as the red planet', 'options': ['Venus', 'Mars', 'Jupiter', 'Mercury'],
        'correct': [1], 'explanation': 'Same question with the options shuffled.',
      },
      {
        'subject_id': existing.subjectId, 'lang': existing.lang, 'text': existing.text, 'options': existing.options,
        'correct': existing.correct, 'explanation': existing.explanation,
      },
      {'subject_id': 'physics', 'lang': 'en', 'text': 'Bad?', 'options': ['a'], 'correct': [3], 'explanation': 'x'},
    ];
    final dry = await svc.validateImport(items);
    expect(dry['inserted'], 1);
    expect((dry['duplicates'] as List).length, 2);
    expect((dry['invalid'] as List).length, 1);
    final before = (await content.allQuestions('physics')).length;
    await svc.importQuestions(items);
    expect((await content.allQuestions('physics')).length, before + 1);
    final progress = await svc.bankProgress();
    expect(progress.firstWhere((r) => r['subject_id'] == 'physics')['missing_translation'], 1);
  });
}
