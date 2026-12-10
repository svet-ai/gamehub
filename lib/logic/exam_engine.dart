import 'dart:math';

import '../models/models.dart';

/// Pure, testable exam logic: question selection, option shuffling and scoring.
/// The server re-scores every submitted attempt (`submit_attempt`), so this is for instant feedback.
class ExamEngine {
  ExamEngine({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// UNT scoring rule: single-answer = all or nothing; multiple-answer = full points minus one per
  /// error (a wrong pick or a missed correct option), never below zero.
  static int scoreAnswer(Question q, List<int> selected) {
    if (selected.isEmpty) return 0;
    if (q.kind == QuestionKind.single) {
      return selected.length == 1 && q.correct.contains(selected.first) ? q.points : 0;
    }
    final sel = selected.toSet();
    final cor = q.correct.toSet();
    final errors = sel.difference(cor).length + cor.difference(sel).length;
    return max(q.points - errors, 0);
  }

  static bool isCorrect(Question q, List<int> selected) {
    final sel = selected.toSet();
    final cor = q.correct.toSet();
    return sel.length == cor.length && sel.containsAll(cor);
  }

  /// Picks [count] questions, preferring the requested filters and avoiding repeats.
  ///
  /// Rotation rule (when [lastSeen] is given): a question shown to this user within the last
  /// 7 days is never picked; questions never seen come first, then the ones seen longest ago.
  /// [lastSeen] maps a question key (see [rotationKey]) to the time it was last shown.
  List<Question> pick(
    List<Question> pool, {
    required int count,
    String? topicId,
    Difficulty? difficulty,
    QuestionKind? kind,
    Set<String> exclude = const {},
    Map<String, DateTime>? lastSeen,
    DateTime? now,
  }) {
    final filtered = pool
        .where((q) => q.isActive)
        .where((q) => topicId == null || q.topicId == topicId)
        .where((q) => difficulty == null || q.difficulty == difficulty)
        .where((q) => kind == null || q.kind == kind)
        .where((q) => !exclude.contains(q.id))
        .toList()
      ..shuffle(_random);
    if (lastSeen == null) return filtered.take(count).toList();
    return rotate(filtered, lastSeen, now: now).take(count).toList();
  }

  static const rotationWindow = Duration(days: 7);

  static String rotationKey(Question q) => q.translationGroup ?? q.id;

  /// Orders [candidates] for the rotation rule and drops those seen within [rotationWindow].
  /// Keeps the incoming (shuffled) order among never-seen questions.
  static List<Question> rotate(List<Question> candidates, Map<String, DateTime> lastSeen, {DateTime? now}) {
    final t = (now ?? DateTime.now()).toUtc();
    final unseen = <Question>[];
    final old = <(Question, DateTime)>[];
    final keys = <String>{};
    for (final q in candidates) {
      final k = rotationKey(q);
      if (!keys.add(k)) continue; // never the same question twice in one test
      final seen = lastSeen[k];
      if (seen == null) {
        unseen.add(q);
      } else if (t.difference(seen.toUtc()) >= rotationWindow) {
        old.add((q, seen));
      }
    }
    old.sort((a, b) => a.$2.compareTo(b.$2));
    return [...unseen, ...old.map((e) => e.$1)];
  }

  /// How many active questions in [pool] are currently blocked by the 7-day rule.
  static int blockedCount(List<Question> pool, Map<String, DateTime> lastSeen, {DateTime? now}) {
    final t = (now ?? DateTime.now()).toUtc();
    return pool.where((q) {
      final s = lastSeen[rotationKey(q)];
      return q.isActive && s != null && t.difference(s.toUtc()) < rotationWindow;
    }).length;
  }

  /// Builds one UNT section. Profile subjects follow the 30 single + 10 multiple format when the bank allows.
  List<Question> buildSection(Subject subject, List<Question> pool,
      {Map<String, int>? profileFormat, Map<String, DateTime>? lastSeen, DateTime? now}) {
    if (subject.kind == SubjectKind.compulsory) {
      return pick(pool, count: subject.untQuestions, kind: QuestionKind.single, lastSeen: lastSeen, now: now);
    }
    final singleTarget = profileFormat?['single'] ?? 30;
    final multipleTarget = profileFormat?['multiple'] ?? 10;
    final singles = pick(pool, count: singleTarget, kind: QuestionKind.single, lastSeen: lastSeen, now: now);
    final multiples = pick(pool, count: multipleTarget, kind: QuestionKind.multiple, lastSeen: lastSeen, now: now);
    return [...singles, ...multiples];
  }

  /// Returns a display order for the options so answers are not always in the same position.
  List<int> shuffledOrder(int optionCount) => List<int>.generate(optionCount, (i) => i)..shuffle(_random);

  /// Weakest subjects first (lowest accuracy with at least [minAnswers] answers).
  static List<MapEntry<String, double>> weakestSubjects(List<Attempt> attempts, {int minAnswers = 3}) {
    final total = <String, int>{};
    final correct = <String, int>{};
    for (final a in attempts) {
      for (final r in a.answers) {
        total[r.subjectId] = (total[r.subjectId] ?? 0) + 1;
        if (r.isCorrect) correct[r.subjectId] = (correct[r.subjectId] ?? 0) + 1;
      }
    }
    final list = total.entries
        .where((e) => e.value >= minAnswers)
        .map((e) => MapEntry(e.key, (correct[e.key] ?? 0) / e.value))
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return list;
  }

  /// Readiness 0..1: average of the last five simulation percentages, or practice accuracy if none.
  static double readiness(List<Attempt> attempts) {
    final sims = attempts.where((a) => a.mode == TestMode.simulation).toList()
      ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    if (sims.isNotEmpty) {
      final recent = sims.take(5).toList();
      return recent.fold<double>(0, (s, a) => s + a.percent) / recent.length;
    }
    final answered = attempts.fold<int>(0, (s, a) => s + a.totalQuestions);
    if (answered == 0) return 0;
    final right = attempts.fold<int>(0, (s, a) => s + a.correctCount);
    return right / answered;
  }
}

/// RFC 4122 version 4 UUID from a secure random source (used for offline-created attempts).
String newUuid() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String hex(int i) => b[i].toRadixString(16).padLeft(2, '0');
  final s = List<String>.generate(16, hex).join();
  return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
}

String normalizeText(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
