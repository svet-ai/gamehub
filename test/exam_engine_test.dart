import 'dart:math';

import 'package:elanplair_up/logic/exam_engine.dart';
import 'package:elanplair_up/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Question q(String id, {QuestionKind kind = QuestionKind.single, List<int> correct = const [0], int points = 1}) =>
    Question(
      id: id,
      subjectId: 'mathematics',
      topicId: null,
      lang: 'en',
      difficulty: Difficulty.medium,
      kind: kind,
      text: 'Question $id',
      options: const ['a', 'b', 'c', 'd', 'e', 'f'],
      correct: correct,
      explanation: 'because',
      points: points,
    );

void main() {
  group('UNT scoring', () {
    test('single answer is all or nothing', () {
      final s = q('1');
      expect(ExamEngine.scoreAnswer(s, [0]), 1);
      expect(ExamEngine.scoreAnswer(s, [1]), 0);
      expect(ExamEngine.scoreAnswer(s, []), 0);
      expect(ExamEngine.scoreAnswer(s, [0, 1]), 0);
    });

    test('multiple answer loses one point per error', () {
      final m = q('2', kind: QuestionKind.multiple, correct: [0, 2], points: 2);
      expect(ExamEngine.scoreAnswer(m, [0, 2]), 2);
      expect(ExamEngine.scoreAnswer(m, [0]), 1); // one missed
      expect(ExamEngine.scoreAnswer(m, [0, 2, 3]), 1); // one extra
      expect(ExamEngine.scoreAnswer(m, [1, 3]), 0); // never negative
      expect(ExamEngine.isCorrect(m, [2, 0]), isTrue);
      expect(ExamEngine.isCorrect(m, [0]), isFalse);
    });
  });

  group('question picking', () {
    final pool = [
      for (var i = 0; i < 40; i++) q('s$i'),
      for (var i = 0; i < 15; i++) q('m$i', kind: QuestionKind.multiple, correct: [0, 1], points: 2),
    ];

    test('pick respects count, filters and exclusions without repeats', () {
      final e = ExamEngine(random: Random(1));
      final picked = e.pick(pool, count: 10, kind: QuestionKind.single, exclude: {'s0', 's1'});
      expect(picked.length, 10);
      expect(picked.map((x) => x.id).toSet().length, 10);
      expect(picked.every((x) => x.kind == QuestionKind.single && x.id != 's0' && x.id != 's1'), isTrue);
    });

    test('profile section follows 30 single + 10 multiple', () {
      final e = ExamEngine(random: Random(2));
      const subject = Subject(
        id: 'mathematics',
        kind: SubjectKind.profile,
        name: {'en': 'Mathematics'},
        icon: 'calculate',
        color: 0xFF7C4DFF,
        untQuestions: 40,
        untMaxPoints: 50,
        languages: ['kk', 'ru', 'en'],
        topics: [],
      );
      final section = e.buildSection(subject, pool);
      expect(section.where((x) => x.kind == QuestionKind.single).length, 30);
      expect(section.where((x) => x.kind == QuestionKind.multiple).length, 10);
      final max = section.fold<int>(0, (a, x) => a + x.points);
      expect(max, 50);
    });

    test('shuffledOrder is a permutation', () {
      final order = ExamEngine(random: Random(3)).shuffledOrder(4);
      expect(order.toSet(), {0, 1, 2, 3});
    });
  });

  test('newUuid produces v4 UUIDs', () {
    final ids = {for (var i = 0; i < 100; i++) newUuid()};
    expect(ids.length, 100);
    expect(ids.every((s) => RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(s)),
        isTrue);
  });
}
