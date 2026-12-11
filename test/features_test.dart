import 'dart:io';
import 'dart:math';

import 'package:elanplair_up/logic/exam_engine.dart';
import 'package:elanplair_up/logic/study_logic.dart';
import 'package:elanplair_up/models/models.dart';
import 'package:elanplair_up/screens/study/flashcards_screen.dart';
import 'package:elanplair_up/screens/study/mind_maps_screen.dart';
import 'package:elanplair_up/services/account_requests.dart';
import 'package:elanplair_up/services/admin_service.dart';
import 'package:elanplair_up/services/auth_service.dart';
import 'package:elanplair_up/services/content_repository.dart';
import 'package:elanplair_up/services/local_db.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:elanplair_up/services/progress_repository.dart';
import 'package:elanplair_up/services/question_history.dart';
import 'package:elanplair_up/services/study_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

Question q(
  String id, {
  List<int> correct = const [0],
  QuestionKind kind = QuestionKind.single,
  String explanation = 'Because.',
  Difficulty d = Difficulty.medium,
  String subject = 'physics',
}) => Question(
  id: id,
  subjectId: subject,
  topicId: null,
  lang: 'en',
  difficulty: d,
  kind: kind,
  text: 'Question $id',
  options: const ['A', 'B', 'C', 'D', 'E'],
  correct: correct,
  explanation: explanation,
  points: kind == QuestionKind.single ? 1 : 2,
);

Attempt attempt(
  String id,
  DateTime at,
  List<(String subject, bool ok)> answers, {
  TestMode mode = TestMode.practice,
  int seconds = 60,
}) => Attempt(
  id: id,
  mode: mode,
  lang: 'en',
  subjectIds: answers.map((a) => a.$1).toSet().toList(),
  startedAt: at.subtract(Duration(seconds: seconds)),
  finishedAt: at,
  durationSeconds: seconds,
  answers: [
    for (var i = 0; i < answers.length; i++)
      AnswerRecord(
        questionId: '$id-$i',
        subjectId: answers[i].$1,
        selected: const [0],
        isCorrect: answers[i].$2,
        points: answers[i].$2 ? 1 : 0,
        maxPoints: 1,
        timeSeconds: 10,
      ),
  ],
);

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

  AdminService adminFor(String Function() uid) =>
      AdminService(db: db, store: store, content: content, currentUserId: uid);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    store = LocalStore.at(await Directory.systemTemp.createTemp('elanplair_features'));
    content = ContentRepository(store: store, loadAsset: (p) => File(p).readAsString());
    await content.init();
    auth = await newAuth();
  });

  group('account requests', () {
    test('a request is stored with a hashed password and duplicates are refused', () async {
      await auth.setupAdmin('Head_Admin', 'Strong2026');
      await auth.logout();
      final requests = AccountRequests(db);
      final r = await requests.submit(username: 'dana_k', password: 'Student2026', fullName: 'Dana K', school: '№12');
      expect(r['status'], AccountRequests.pending);
      expect(r.containsKey('password'), isFalse);
      expect(db.requests.toString(), isNot(contains('Student2026')));
      await expectLater(
        requests.submit(username: 'DANA_K', password: 'Student2026', fullName: 'Dana'),
        throwsA(predicate((e) => e is AppError && e.code == 'err_REQUEST_EXISTS')),
      );
      await expectLater(
        requests.submit(username: 'head_admin', password: 'Student2026', fullName: 'X Y'),
        throwsA(predicate((e) => e is AppError && e.code == 'err_USERNAME_TAKEN')),
      );
      await expectLater(
        requests.submit(username: 'ok_name', password: 'short', fullName: 'X Y'),
        throwsA(isA<AppError>()),
      );
      // Survives an app restart.
      final reopened = LocalDb(store);
      await reopened.load();
      expect(reopened.requests.single['username'], 'dana_k');
    });

    test('approval creates a working student account; only admins can decide', () async {
      final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
      final svc = adminFor(() => admin.id);
      final r = await AccountRequests(db).submit(username: 'aibek', password: 'Student2026', fullName: 'Aibek S');

      final other = await svc.createUser(username: 'student_x', password: 'Temp12345');
      final asStudent = adminFor(() => other['id'] as String);
      expect(
        () => asStudent.approveRequest(r['id'] as String),
        throwsA(predicate((e) => e is AppError && e.code == 'err_ADMIN_ONLY')),
      );
      expect(() => asStudent.requests(), throwsA(isA<AppError>()));

      expect(svc.pendingRequests, 1);
      final id = await svc.approveRequest(r['id'] as String, untLevel: 'intermediate');
      expect(svc.pendingRequests, 0);
      expect(db.requests.single['status'], AccountRequests.approved);
      expect(db.requests.single.containsKey('password'), isFalse, reason: 'hash removed after the decision');
      expect(
        () => svc.approveRequest(r['id'] as String),
        throwsA(predicate((e) => e is AppError && e.code == 'err_REQUEST_DECIDED')),
      );
      expect(svc.audit(), completion(contains(predicate((m) => (m as Map)['action'] == 'request_approved'))));

      await auth.logout();
      final student = await auth.login('aibek', 'Student2026');
      expect(student.id, id);
      expect(student.isAdmin, isFalse);
      expect(student.mustChangePassword, isFalse);
      expect(student.untLevel, 'intermediate');
    });

    test('rejected requests keep a reason and the student may ask again', () async {
      final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
      final svc = adminFor(() => admin.id);
      final requests = AccountRequests(db);
      final r = await requests.submit(username: 'mira', password: 'Student2026', fullName: 'Mira A');
      await svc.rejectRequest(r['id'] as String, reason: 'Unknown school');
      expect(requests.latestFor('MIRA')!['status'], AccountRequests.rejected);
      expect(requests.latestFor('mira')!['reason'], 'Unknown school');
      await auth.logout();
      await expectLater(auth.login('mira', 'Student2026'), throwsA(isA<AppError>()));
      final again = await requests.submit(username: 'mira', password: 'Student2026', fullName: 'Mira A');
      expect(again['status'], AccountRequests.pending);
    });
  });

  group('admin', () {
    test('UNT level and target score are validated and saved', () async {
      final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
      final svc = adminFor(() => admin.id);
      final s = await svc.createUser(username: 'amina', password: 'Temp12345');
      await svc.setUntLevel(s['id'] as String, level: 'advanced', targetScore: 120);
      expect(db.accountById(s['id'] as String)!['unt_level'], 'advanced');
      expect(db.accountById(s['id'] as String)!['target_score'], 120);
      expect(() => svc.setUntLevel(s['id'] as String, level: 'genius'), throwsA(isA<AppError>()));
      expect(() => svc.setUntLevel(s['id'] as String, targetScore: 200), throwsA(isA<AppError>()));
    });

    test('export and import move accounts and learning data to another device', () async {
      final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
      final svc = adminFor(() => admin.id);
      final s = await svc.createUser(username: 'timur', password: 'Temp12345');
      final sid = s['id'] as String;
      final progress = ProgressRepository(store: store, userId: sid);
      await progress.load();
      await progress.addAttempt(attempt('t1', DateTime.now(), [('physics', true), ('physics', false)]));
      await progress.toggleBookmark('qb');
      final study = StudyRepository(store: store, userId: sid);
      await study.load();
      await study.saveNote(title: 'Ohm', body: 'I = U/R');

      final backup = await svc.exportData();
      expect(backup.toString(), isNot(contains('Temp12345')));
      expect(backup.toString(), isNot(contains('Strong2026')));

      // Second device: its own administrator.
      final store2 = LocalStore.at(await Directory.systemTemp.createTemp('elanplair_device2'));
      final db2 = LocalDb(store2);
      await db2.load();
      final auth2 = AuthService(store: store2, db: db2);
      final admin2 = await auth2.setupAdmin('Admin_Two', 'Strong2026');
      final svc2 = AdminService(db: db2, store: store2, content: content, currentUserId: () => admin2.id);
      final report = await svc2.importData(backup);
      expect(report['added'], 2); // Head_Admin and timur (different usernames from Admin_Two)
      expect((report['skipped'] as List), isEmpty);
      await auth2.logout();
      final moved = await auth2.login('timur', 'Temp12345');
      expect(moved.id, sid);
      final p2 = ProgressRepository(store: store2, userId: sid);
      await p2.load();
      expect(p2.attempts.single.id, 't1');
      expect(p2.bookmarks, {'qb'});
      final st2 = StudyRepository(store: store2, userId: sid);
      await st2.load();
      expect(st2.notes.single['title'], 'Ohm');
      // Importing the same file again adds nothing and duplicates nothing.
      await auth2.logout();
      await auth2.login('Admin_Two', 'Strong2026');
      final again = await svc2.importData(backup);
      expect(again['added'], 0);
      expect(again['merged'], 2);
      await p2.load();
      expect(p2.attempts.length, 1);
      expect(() => svc2.importData({'format': 'other'}), throwsA(isA<AppError>()));
    });

    test('deleting a student removes their study data too', () async {
      final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
      final svc = adminFor(() => admin.id);
      final s = await svc.createUser(username: 'erlan', password: 'Temp12345');
      final study = StudyRepository(store: store, userId: s['id'] as String);
      await study.load();
      await study.saveNote(title: 'x', body: 'y');
      expect(await store.read('study_${s['id']}'), isNotNull);
      await svc.deleteUser(s['id'] as String);
      expect(await store.read('study_${s['id']}'), isNull);
    });
  });

  group('data survives an app update', () {
    test('study data, history and results are re-read from the same files by a new app instance', () async {
      final admin = await auth.setupAdmin('Head_Admin', 'Strong2026');
      final study = StudyRepository(store: store, userId: admin.id);
      await study.load();
      await study.setExamDate(DateTime(2027, 6, 20, 9));
      await study.addPlan('2027-01-05', 'Physics: optics', subjectId: 'physics');
      await study.reviewCard('q:1', true, now: DateTime(2027, 1, 1));
      await study.saveDaily('2027-01-01', 8, 10);
      await study.addSession(DateTime(2027, 1, 1, 10), 1800);
      await study.saveArena({'p1': 'A', 'p2': 'B', 's1': 300, 's2': 250, 'subject_id': 'physics'});
      final history = QuestionHistory(store: store, userId: admin.id);
      history.markSeen(q('h1'));
      await history.save();
      auth.dispose();

      // "Updated APK": everything is constructed again from the same app storage.
      final auth2 = await newAuth();
      expect((await auth2.restore())?.username, 'Head_Admin', reason: 'persistent login');
      final study2 = StudyRepository(store: store, userId: admin.id);
      await study2.load();
      expect(study2.examDate, DateTime(2027, 6, 20, 9));
      expect(study2.plansOn('2027-01-05').single['title'], 'Physics: optics');
      expect(study2.boxOf('q:1'), 1);
      expect(study2.isDue('q:1', DateTime(2027, 1, 1)), isFalse);
      expect(study2.isDue('q:1', DateTime(2027, 1, 2)), isTrue);
      expect(study2.dailyResult('2027-01-01'), {'correct': 8, 'total': 10});
      expect(study2.sessionSecondsByDay['2027-01-01'], 1800);
      expect(study2.arenaMatches.single['s1'], 300);
      final h2 = QuestionHistory(store: store, userId: admin.id);
      await h2.load();
      expect(h2.seenAt(q('h1')), isNotNull);
    });
  });

  group('study logic', () {
    test('step-by-step solutions split sentences but not decimals', () {
      final steps = StudyLogic.solutionSteps('v = s/t. Here s = 2.5 km and t = 0.5 h. So v = 5 km/h.');
      expect(steps, ['v = s/t.', 'Here s = 2.5 km and t = 0.5 h.', 'So v = 5 km/h.']);
      expect(StudyLogic.solutionSteps(''), isEmpty);
    });

    test('50/50 hides only wrong options and keeps a correct one', () {
      for (var seed = 0; seed < 20; seed++) {
        final single = StudyLogic.fiftyFifty(q('s', correct: [3]), Random(seed));
        expect(single.length, 2);
        expect(single.contains(3), isFalse);
        final multi = StudyLogic.fiftyFifty(q('m', correct: [0, 2], kind: QuestionKind.multiple), Random(seed));
        expect(multi.length, 1);
        expect(multi.intersection({0, 2}), isEmpty);
      }
    });

    test('daily challenge is fixed for a day and user, and changes next day', () {
      final pool = [for (var i = 0; i < 60; i++) q('d$i')];
      final a = StudyLogic.dailyChallenge(pool, DateTime(2027, 1, 1, 8), 'u1').map((e) => e.id).toList();
      final b = StudyLogic.dailyChallenge(
        pool.reversed.toList(),
        DateTime(2027, 1, 1, 22),
        'u1',
      ).map((e) => e.id).toList();
      final c = StudyLogic.dailyChallenge(pool, DateTime(2027, 1, 2), 'u1').map((e) => e.id).toList();
      expect(a.length, 10);
      expect(a, b);
      expect(a, isNot(c));
    });

    test('streak counts consecutive days ending today or yesterday', () {
      final today = DateTime(2027, 3, 10);
      expect(StudyLogic.streak({'2027-03-10', '2027-03-09', '2027-03-08', '2027-03-06'}, today), 3);
      expect(StudyLogic.streak({'2027-03-09', '2027-03-08'}, today), 2);
      expect(StudyLogic.streak({'2027-03-07'}, today), 0);
    });

    test('Leitner boxes move up on known cards and reset on unknown', () {
      expect(StudyLogic.nextBox(0, true), 1);
      expect(StudyLogic.nextBox(4, true), 5);
      expect(StudyLogic.nextBox(5, true), 5);
      expect(StudyLogic.nextBox(4, false), 1);
      expect(StudyLogic.nextDue(3, DateTime(2027, 1, 1, 15)), DateTime(2027, 1, 5));
    });

    test('adaptive difficulty follows recent accuracy, falling back to the UNT level', () {
      final now = DateTime.now();
      expect(StudyLogic.adaptiveDifficulty(const [], 'physics', untLevel: 'advanced'), Difficulty.advanced);
      expect(StudyLogic.adaptiveDifficulty(const [], 'physics'), Difficulty.medium);
      final strong = [
        attempt('a', now, [for (var i = 0; i < 10; i++) ('physics', i != 0)]),
      ];
      expect(StudyLogic.adaptiveDifficulty(strong, 'physics'), Difficulty.advanced);
      final weak = [
        attempt('b', now, [for (var i = 0; i < 10; i++) ('physics', i < 3)]),
      ];
      expect(StudyLogic.adaptiveDifficulty(weak, 'physics', untLevel: 'advanced'), Difficulty.easy);
      final pool = [
        q('e1', d: Difficulty.easy),
        q('m1'),
        q('a1', d: Difficulty.advanced),
        q('a2', d: Difficulty.advanced),
      ];
      final picked = StudyLogic.adaptivePick(ExamEngine(random: Random(1)), pool, Difficulty.advanced, 3);
      expect(picked.take(2).every((x) => x.difficulty == Difficulty.advanced), isTrue);
      expect(picked[2].difficulty, Difficulty.medium);
    });

    test('predicted score scales accuracy to UNT points with a range', () {
      final subjects = content.compulsory;
      final now = DateTime.now();
      final attempts = [
        attempt('p', now, [
          for (var i = 0; i < 20; i++) ('history_kz', i < 15),
          for (var i = 0; i < 20; i++) ('reading_literacy', i < 10),
          for (var i = 0; i < 20; i++) ('math_literacy', true),
        ]),
      ];
      final p = StudyLogic.predictScore(attempts, subjects);
      expect(p.max, 40);
      // 0.75*20 + 0.5*10 + 1.0*10 = 30
      expect(p.score, 30);
      expect(p.low, lessThan(30));
      expect(p.high, greaterThan(30));
      expect(StudyLogic.predictScore(const [], subjects).score, 0);
    });

    test('weekly report counts only the period and compares subjects', () {
      final monday = StudyLogic.startOfWeek(DateTime(2027, 3, 10));
      expect(monday, DateTime(2027, 3, 8));
      final attempts = [
        attempt('w1', DateTime(2027, 3, 9, 10), [
          ('physics', true),
          ('physics', true),
          ('physics', true),
          ('chemistry', false),
          ('chemistry', false),
          ('chemistry', true),
        ]),
        attempt('w2', DateTime(2027, 3, 1, 10), [('physics', false)]),
      ];
      final s = StudyLogic.periodStats(attempts, monday, monday.add(const Duration(days: 7)), extraStudySeconds: 600);
      expect(s.tests, 1);
      expect(s.answered, 6);
      expect(s.studySeconds, 660);
      expect(s.strongest!.key, 'physics');
      expect(s.weakest!.key, 'chemistry');
      final cmp = StudyLogic.subjectStats(attempts, 'physics');
      expect(cmp.answered, 4);
      expect(cmp.accuracy, 0.75);
    });

    test('arena rewards correct and fast answers; countdown never goes negative', () {
      expect(StudyLogic.arenaPoints(false, 1000), 0);
      expect(StudyLogic.arenaPoints(true, 0), 150);
      expect(StudyLogic.arenaPoints(true, 30000), 100);
      expect(StudyLogic.arenaPoints(true, 15000), 125);
      expect(StudyLogic.countdown(DateTime(2027, 6, 20), DateTime(2027, 6, 18)), const Duration(days: 2));
      expect(StudyLogic.countdown(DateTime(2027, 6, 20), DateTime(2027, 6, 21)), Duration.zero);
    });
  });

  group('offline content', () {
    test('formula collection is bundled with titles in all three languages', () async {
      final formulas = await content.formulas();
      expect(formulas.length, greaterThanOrEqualTo(50));
      final ids = <String>{};
      for (final f in formulas) {
        expect(ids.add(f['id'] as String), isTrue, reason: 'duplicate ${f['id']}');
        expect(content.subject(f['subject_id'] as String), isNotNull);
        for (final l in ['kk', 'ru', 'en']) {
          expect(((f['title'] as Map)[l] as String).trim(), isNotEmpty, reason: '${f['id']} $l');
        }
      }
    });

    test('mind maps are built from topics and lessons, with own nodes attached', () {
      final s = content.subject('history_kz')!;
      final lessons = content.lessons(s.id, 'kk');
      final mine = [
        {'id': 'mine-1', 'parent': 'topic:${s.topics.first.id}', 'text': 'My idea'},
        {'id': 'mine-2', 'parent': 'mine-1', 'text': 'Detail'},
      ];
      final root = buildMindMap(s, lessons, mine, 'kk');
      expect(root.children.length, greaterThanOrEqualTo(s.topics.length));
      final first = root.children.first;
      final own = first.children.firstWhere((n) => n.mine);
      expect(own.text, 'My idea');
      expect(own.children.single.text, 'Detail');
      final facts = root.children.expand((t) => t.children).expand((l) => l.children).where((n) => !n.mine);
      expect(facts, isNotEmpty);
    });

    test('flashcards come from single-answer questions and own cards', () {
      final cards = flashcardsFrom(
        [
          q('f1', correct: [1]),
          q('f2', kind: QuestionKind.multiple, correct: [0, 1]),
        ],
        [
          {'id': 'custom-1', 'subject_id': 'physics', 'front': 'F', 'back': 'B'},
          {'id': 'custom-2', 'subject_id': 'chemistry', 'front': 'F', 'back': 'B'},
        ],
        'physics',
      );
      expect(cards.length, 2);
      expect(cards.first.back, startsWith('B'));
      expect(cards.last.custom, isTrue);
    });
  });

  group('versioning', () {
    test('pubspec version matches the newest CHANGELOG section and is not the old fixed 1.0.0', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final m = RegExp(r'^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$', multiLine: true).firstMatch(pubspec)!;
      final name = '${m[1]}.${m[2]}.${m[3]}';
      final build = int.parse(m[4]!);
      expect(name, isNot('1.0.0'));
      final log = File('CHANGELOG.md').readAsStringSync();
      final sections = RegExp(r'^## \[(\d+\.\d+\.\d+)\] \(build (\d+)\)', multiLine: true).allMatches(log).toList();
      expect(sections.first[1], name);
      expect(int.parse(sections.first[2]!), build);
      final builds = sections.map((s) => int.parse(s[2]!)).toList();
      for (var i = 1; i < builds.length; i++) {
        expect(builds[i - 1], greaterThan(builds[i]), reason: 'build numbers must increase and never repeat');
      }
    });

    test('tools/version.py check passes', () {
      final r = Process.runSync('python3', ['tools/version.py', 'check']);
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    });
  });
}
