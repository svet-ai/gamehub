import 'dart:math';

import '../models/models.dart';
import 'exam_engine.dart';

/// Pure, testable logic behind the offline study features.
class StudyLogic {
  StudyLogic._();

  // ---------------- dates ----------------

  static String dayKey(DateTime d) {
    final l = d.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Monday of the week that contains [d].
  static DateTime startOfWeek(DateTime d) => startOfDay(d).subtract(Duration(days: d.weekday - 1));

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  // ---------------- UNT countdown ----------------

  /// Remaining time until [exam]; zero when the date has passed.
  static Duration countdown(DateTime exam, DateTime now) {
    final d = exam.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  // ---------------- adaptive difficulty ----------------

  /// Difficulty for the next practice in [subjectId], from the student's recent accuracy there
  /// (last [window] answers). Without enough answers the administrator-set UNT level is used.
  static Difficulty adaptiveDifficulty(List<Attempt> attempts, String subjectId, {String? untLevel, int window = 20}) {
    final recent = <AnswerRecord>[];
    final ordered = [...attempts]..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    for (final a in ordered) {
      for (final r in a.answers) {
        if (r.subjectId == subjectId) recent.add(r);
        if (recent.length >= window) break;
      }
      if (recent.length >= window) break;
    }
    if (recent.length < 5) {
      return switch (untLevel) {
        'advanced' => Difficulty.advanced,
        'beginner' => Difficulty.easy,
        _ => Difficulty.medium,
      };
    }
    final acc = recent.where((r) => r.isCorrect).length / recent.length;
    if (acc >= 0.8) return Difficulty.advanced;
    if (acc >= 0.55) return Difficulty.medium;
    return Difficulty.easy;
  }

  /// Picks questions around [target] difficulty: the target first, then the neighbouring level.
  static List<Question> adaptivePick(
    ExamEngine engine,
    List<Question> pool,
    Difficulty target,
    int count, {
    Map<String, DateTime>? lastSeen,
  }) {
    final order = switch (target) {
      Difficulty.easy => [Difficulty.easy, Difficulty.medium, Difficulty.advanced],
      Difficulty.medium => [Difficulty.medium, Difficulty.advanced, Difficulty.easy],
      Difficulty.advanced => [Difficulty.advanced, Difficulty.medium, Difficulty.easy],
    };
    final out = <Question>[];
    final keys = <String>{};
    for (final d in order) {
      for (final q in engine.pick(pool, count: count, difficulty: d, lastSeen: lastSeen)) {
        if (out.length >= count) break;
        if (keys.add(ExamEngine.rotationKey(q))) out.add(q);
      }
    }
    return out;
  }

  // ---------------- step-by-step solutions ----------------

  /// Splits an explanation into ordered solution steps (sentences, or `;`/line separated parts).
  /// Decimal points such as "2.5" and abbreviations followed by a digit do not split.
  static List<String> solutionSteps(String explanation) {
    final text = explanation.trim();
    if (text.isEmpty) return const [];
    final parts = text
        .split(RegExp(r'(?<=[.!?;])\s+(?=[^\s])|\n+|(?<=:)\s+(?=\d)'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    // Re-join fragments that are too short to stand alone.
    final steps = <String>[];
    for (final p in parts) {
      if (steps.isNotEmpty && p.length < 4) {
        steps[steps.length - 1] = '${steps.last} $p';
      } else {
        steps.add(p);
      }
    }
    return steps;
  }

  // ---------------- 50/50 ----------------

  /// Two wrong options to hide for a single-answer question with at least four options;
  /// for a multiple-answer question, one wrong option. Returns option indices.
  static Set<int> fiftyFifty(Question q, Random random) {
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (!q.correct.contains(i)) i,
    ]..shuffle(random);
    final n = q.kind == QuestionKind.single ? min(2, wrong.length - 1) : min(1, wrong.length - 1);
    return wrong.take(max(n, 0)).toSet();
  }

  // ---------------- daily challenge ----------------

  static int _seed(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  /// The same [count] questions all day for this user; a new set every day.
  static List<Question> dailyChallenge(List<Question> pool, DateTime day, String userId, {int count = 10}) {
    final sorted = pool.where((q) => q.isActive).toList()..sort((a, b) => a.id.compareTo(b.id));
    final unique = <Question>[];
    final keys = <String>{};
    for (final q in sorted) {
      if (keys.add(ExamEngine.rotationKey(q))) unique.add(q);
    }
    unique.shuffle(Random(_seed('${dayKey(day)}|$userId')));
    return unique.take(count).toList();
  }

  /// Number of consecutive days, ending today or yesterday, that appear in [days].
  static int streak(Set<String> days, DateTime today) {
    var d = startOfDay(today);
    if (!days.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  // ---------------- flashcards (Leitner boxes) ----------------

  static const boxIntervalsDays = [0, 1, 2, 4, 8, 16];

  /// Box 1–5 after an answer: correct moves up one box, wrong goes back to box 1.
  static int nextBox(int box, bool known) => known ? min(box + 1, 5) : 1;

  static DateTime nextDue(int box, DateTime now) =>
      startOfDay(now).add(Duration(days: boxIntervalsDays[box.clamp(0, 5)]));

  // ---------------- predicted UNT score ----------------

  /// Predicts a UNT score for the compulsory subjects plus a profile pair from the student's
  /// accuracy per subject. Subjects without data use the overall accuracy and widen the range.
  static ScorePrediction predictScore(List<Attempt> attempts, List<Subject> subjects) {
    final total = <String, int>{};
    final points = <String, int>{};
    final maxPoints = <String, int>{};
    for (final a in attempts) {
      for (final r in a.answers) {
        total[r.subjectId] = (total[r.subjectId] ?? 0) + 1;
        points[r.subjectId] = (points[r.subjectId] ?? 0) + r.points;
        maxPoints[r.subjectId] = (maxPoints[r.subjectId] ?? 0) + r.maxPoints;
      }
    }
    final allMax = maxPoints.values.fold<int>(0, (s, v) => s + v);
    final overall = allMax == 0 ? 0.0 : points.values.fold<int>(0, (s, v) => s + v) / allMax;
    var predicted = 0.0;
    var spread = 0.0;
    var max = 0;
    final parts = <SubjectPrediction>[];
    for (final s in subjects) {
      final n = total[s.id] ?? 0;
      final m = maxPoints[s.id] ?? 0;
      final rate = m == 0 ? overall : (points[s.id] ?? 0) / m;
      final p = rate * s.untMaxPoints;
      // Uncertainty shrinks with more answers: ±(max * 0.5 / sqrt(n + 1)).
      final err = s.untMaxPoints * 0.5 / sqrt(n + 1);
      predicted += p;
      spread += err * err;
      max += s.untMaxPoints;
      parts.add(SubjectPrediction(s.id, p.round(), s.untMaxPoints, n));
    }
    final sd = sqrt(spread);
    return ScorePrediction(
      score: predicted.round(),
      low: (predicted - sd).clamp(0, max.toDouble()).round(),
      high: (predicted + sd).clamp(0, max.toDouble()).round(),
      max: max,
      subjects: parts,
      answered: total.values.fold(0, (s, v) => s + v),
    );
  }

  // ---------------- reports & comparison ----------------

  static PeriodStats periodStats(List<Attempt> attempts, DateTime from, DateTime to, {int extraStudySeconds = 0}) {
    final inRange = attempts.where((a) => !a.finishedAt.isBefore(from) && a.finishedAt.isBefore(to)).toList();
    final perSubject = <String, ({int answered, int correct})>{};
    for (final a in inRange) {
      for (final r in a.answers) {
        final p = perSubject[r.subjectId] ?? (answered: 0, correct: 0);
        perSubject[r.subjectId] = (answered: p.answered + 1, correct: p.correct + (r.isCorrect ? 1 : 0));
      }
    }
    final days = {for (final a in inRange) dayKey(a.finishedAt)};
    final sims = inRange.where((a) => a.mode == TestMode.simulation).toList();
    return PeriodStats(
      from: from,
      to: to,
      tests: inRange.length,
      answered: inRange.fold(0, (s, a) => s + a.totalQuestions),
      correct: inRange.fold(0, (s, a) => s + a.correctCount),
      studySeconds: inRange.fold(0, (s, a) => s + a.durationSeconds) + extraStudySeconds,
      activeDays: days.length,
      bestSimulation: sims.isEmpty ? null : sims.map((a) => a.score).reduce(max),
      perSubject: perSubject,
    );
  }

  static SubjectStats subjectStats(List<Attempt> attempts, String subjectId) {
    var answered = 0, correct = 0, seconds = 0;
    final byDay = <String, ({int answered, int correct})>{};
    for (final a in attempts) {
      for (final r in a.answers) {
        if (r.subjectId != subjectId) continue;
        answered++;
        seconds += r.timeSeconds;
        if (r.isCorrect) correct++;
        final k = dayKey(a.finishedAt);
        final p = byDay[k] ?? (answered: 0, correct: 0);
        byDay[k] = (answered: p.answered + 1, correct: p.correct + (r.isCorrect ? 1 : 0));
      }
    }
    final keys = byDay.keys.toList()..sort();
    return SubjectStats(
      subjectId: subjectId,
      answered: answered,
      correct: correct,
      avgSeconds: answered == 0 ? 0 : seconds / answered,
      trend: [for (final k in keys) (day: k, accuracy: byDay[k]!.correct / byDay[k]!.answered)],
    );
  }

  // ---------------- local exam arena ----------------

  /// Arena points for one answer: 100 for a correct answer plus up to 50 for speed.
  static int arenaPoints(bool correct, int millis, {int limitMillis = 30000}) {
    if (!correct) return 0;
    final left = (limitMillis - millis).clamp(0, limitMillis);
    return 100 + (50 * left / limitMillis).round();
  }
}

class SubjectPrediction {
  final String subjectId;
  final int score;
  final int max;
  final int answered;
  const SubjectPrediction(this.subjectId, this.score, this.max, this.answered);
}

class ScorePrediction {
  final int score;
  final int low;
  final int high;
  final int max;
  final int answered;
  final List<SubjectPrediction> subjects;
  const ScorePrediction({
    required this.score,
    required this.low,
    required this.high,
    required this.max,
    required this.subjects,
    required this.answered,
  });
}

class PeriodStats {
  final DateTime from;
  final DateTime to;
  final int tests;
  final int answered;
  final int correct;
  final int studySeconds;
  final int activeDays;
  final int? bestSimulation;
  final Map<String, ({int answered, int correct})> perSubject;
  const PeriodStats({
    required this.from,
    required this.to,
    required this.tests,
    required this.answered,
    required this.correct,
    required this.studySeconds,
    required this.activeDays,
    required this.bestSimulation,
    required this.perSubject,
  });

  double get accuracy => answered == 0 ? 0 : correct / answered;

  MapEntry<String, double>? get strongest => _ranked.isEmpty ? null : _ranked.last;
  MapEntry<String, double>? get weakest => _ranked.isEmpty ? null : _ranked.first;

  List<MapEntry<String, double>> get _ranked =>
      perSubject.entries
          .where((e) => e.value.answered >= 3)
          .map((e) => MapEntry(e.key, e.value.correct / e.value.answered))
          .toList()
        ..sort((a, b) => a.value.compareTo(b.value));
}

class SubjectStats {
  final String subjectId;
  final int answered;
  final int correct;
  final double avgSeconds;
  final List<({String day, double accuracy})> trend;
  const SubjectStats({
    required this.subjectId,
    required this.answered,
    required this.correct,
    required this.avgSeconds,
    required this.trend,
  });

  double get accuracy => answered == 0 ? 0 : correct / answered;
}
