import 'dart:io';
import 'dart:math';

import 'package:elanplair_up/logic/exam_engine.dart';
import 'package:elanplair_up/models/models.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:elanplair_up/services/question_history.dart';
import 'package:flutter_test/flutter_test.dart';

Question q(String id, {String? group, String? topic}) => Question(
      id: id,
      subjectId: 'physics',
      topicId: topic,
      lang: 'en',
      difficulty: Difficulty.advanced,
      kind: QuestionKind.single,
      text: 'Q $id',
      options: const ['a', 'b', 'c', 'd'],
      correct: const [0],
      explanation: 'because',
      points: 1,
      translationGroup: group,
    );

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);
  final pool = [for (var i = 0; i < 10; i++) q('q$i', topic: i < 5 ? 'mech' : 'optics')];

  test('questions seen within 7 days are never picked', () {
    final seen = {for (var i = 0; i < 8; i++) 'q$i': now.subtract(const Duration(days: 2))};
    final picked = ExamEngine(random: Random(1)).pick(pool, count: 10, lastSeen: seen, now: now);
    expect(picked.map((e) => e.id).toSet(), {'q8', 'q9'});
  });

  test('exactly 7 days later a question may appear again', () {
    final seen = {'q0': now.subtract(const Duration(days: 7)), 'q1': now.subtract(const Duration(days: 6, hours: 23))};
    final ids = ExamEngine(random: Random(2)).pick(pool, count: 10, lastSeen: seen, now: now).map((e) => e.id);
    expect(ids, contains('q0'));
    expect(ids, isNot(contains('q1')));
  });

  test('never-seen questions come first, then the oldest seen', () {
    final seen = {
      for (var i = 0; i < 8; i++) 'q$i': now.subtract(Duration(days: 8 + i)),
    };
    final picked = ExamEngine(random: Random(3)).pick(pool, count: 4, lastSeen: seen, now: now).map((e) => e.id).toList();
    expect(picked.take(2).toSet(), {'q8', 'q9'});
    expect(picked.sublist(2), ['q7', 'q6']); // seen 15 and 14 days ago
  });

  test('rule applies within a topic filter', () {
    final seen = {for (var i = 0; i < 5; i++) 'q$i': now.subtract(const Duration(days: 1))};
    final engine = ExamEngine(random: Random(4));
    expect(engine.pick(pool, count: 5, topicId: 'mech', lastSeen: seen, now: now), isEmpty);
    expect(engine.pick(pool, count: 5, topicId: 'optics', lastSeen: seen, now: now).length, 5);
    expect(ExamEngine.blockedCount(pool, seen, now: now), 5);
  });

  test('translations of the same question share one history entry', () {
    final kk = q('kk1', group: 'g1');
    final en = q('en1', group: 'g1');
    final picked = ExamEngine.rotate([kk, en], {'g1': now.subtract(const Duration(hours: 1))}, now: now);
    expect(picked, isEmpty);
    expect(ExamEngine.rotate([kk, en], const {}, now: now).length, 1, reason: 'never twice in one test');
  });

  test('history survives a restart (saved on the device per user)', () async {
    final dir = await Directory.systemTemp.createTemp('history');
    final h1 = QuestionHistory(store: LocalStore.at(dir), userId: 'u1');
    h1.markSeen(q('q1', group: 'g9'), now);
    await h1.save();
    final h2 = QuestionHistory(store: LocalStore.at(dir), userId: 'u1');
    await h2.load();
    expect(h2.lastSeen['g9'], now);
    expect(h2.isBlocked(q('other', group: 'g9'), now.add(const Duration(days: 6))), isTrue);
    expect(h2.isBlocked(q('other', group: 'g9'), now.add(const Duration(days: 7))), isFalse);
    final other = QuestionHistory(store: LocalStore.at(dir), userId: 'u2');
    await other.load();
    expect(other.lastSeen, isEmpty);
  });
}
