import '../models/models.dart';
import 'local_store.dart';

class MistakeEntry {
  final String questionId;
  final String subjectId;
  final int wrongCount;
  final DateTime lastWrongAt;
  final bool resolved;
  const MistakeEntry(this.questionId, this.subjectId, this.wrongCount, this.lastWrongAt, this.resolved);

  Map<String, dynamic> toJson() => {
        'question_id': questionId,
        'subject_id': subjectId,
        'wrong_count': wrongCount,
        'last_wrong_at': lastWrongAt.toIso8601String(),
        'resolved': resolved,
      };

  factory MistakeEntry.fromJson(Map<String, dynamic> j) => MistakeEntry(
        j['question_id'] as String,
        j['subject_id'] as String,
        (j['wrong_count'] as num?)?.toInt() ?? 1,
        DateTime.tryParse(j['last_wrong_at']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
        j['resolved'] as bool? ?? false,
      );
}

/// The student's learning data, stored on the device per user: results, bookmarks and the
/// mistakes notebook. It is kept after logout and app updates.
class ProgressRepository {
  ProgressRepository({required this.store, required this.userId});

  final LocalStore store;
  final String userId;

  List<Attempt> attempts = [];
  Set<String> bookmarks = {};
  Map<String, MistakeEntry> mistakes = {};

  String get _attemptsKey => 'attempts_$userId';
  String get _bookmarksKey => 'bookmarks_$userId';
  String get _mistakesKey => 'mistakes_$userId';

  Future<void> load() async {
    final a = await store.read(_attemptsKey);
    if (a is List) {
      attempts = a.map((e) => Attempt.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    }
    final b = await store.read(_bookmarksKey);
    if (b is Map) {
      bookmarks = ((b['ids'] as List?) ?? const []).map((e) => e.toString()).toSet();
    }
    final m = await store.read(_mistakesKey);
    if (m is List) {
      mistakes = {
        for (final e in m)
          (e as Map)['question_id'] as String: MistakeEntry.fromJson(Map<String, dynamic>.from(e)),
      };
    }
    attempts.sort((x, y) => y.finishedAt.compareTo(x.finishedAt));
  }

  Future<void> _saveAttempts() => store.write(_attemptsKey, attempts.map((a) => a.toJson()).toList());
  Future<void> _saveBookmarks() => store.write(_bookmarksKey, {'ids': bookmarks.toList()});
  Future<void> _saveMistakes() => store.write(_mistakesKey, mistakes.values.map((m) => m.toJson()).toList());


  Future<void> addAttempt(Attempt attempt) async {
    attempts.insert(0, attempt);
    for (final r in attempt.answers) {
      final prev = mistakes[r.questionId];
      if (r.isCorrect) {
        if (prev != null) {
          mistakes[r.questionId] =
              MistakeEntry(prev.questionId, prev.subjectId, prev.wrongCount, prev.lastWrongAt, true);
        }
      } else {
        mistakes[r.questionId] =
            MistakeEntry(r.questionId, r.subjectId, (prev?.wrongCount ?? 0) + 1, DateTime.now(), false);
      }
    }
    await _saveAttempts();
    await _saveMistakes();
  }

  Future<void> resolveMistake(String questionId) async {
    final m = mistakes[questionId];
    if (m == null) return;
    mistakes[questionId] = MistakeEntry(m.questionId, m.subjectId, m.wrongCount, m.lastWrongAt, true);
    await _saveMistakes();
  }

  List<MistakeEntry> get openMistakes =>
      mistakes.values.where((m) => !m.resolved).toList()..sort((a, b) => b.lastWrongAt.compareTo(a.lastWrongAt));

  bool isBookmarked(String id) => bookmarks.contains(id);

  Future<void> toggleBookmark(String id) async {
    if (!bookmarks.remove(id)) bookmarks.add(id);
    await _saveBookmarks();
  }

  // ---------- statistics (computed locally so they work offline) ----------

  int get testsCompleted => attempts.length;
  int get questionsAnswered => attempts.fold(0, (s, a) => s + a.totalQuestions);
  int get correctAnswers => attempts.fold(0, (s, a) => s + a.correctCount);
  int get studySeconds => attempts.fold(0, (s, a) => s + a.durationSeconds);
  List<Attempt> get simulations => attempts.where((a) => a.mode == TestMode.simulation).toList();
  int? get bestSimulation =>
      simulations.isEmpty ? null : simulations.map((a) => a.score).reduce((a, b) => a > b ? a : b);
  double? get averageSimulation =>
      simulations.isEmpty ? null : simulations.fold<int>(0, (s, a) => s + a.score) / simulations.length;

  Map<String, ({int answered, int correct})> get perSubject {
    final out = <String, ({int answered, int correct})>{};
    for (final a in attempts) {
      for (final r in a.answers) {
        final p = out[r.subjectId] ?? (answered: 0, correct: 0);
        out[r.subjectId] = (answered: p.answered + 1, correct: p.correct + (r.isCorrect ? 1 : 0));
      }
    }
    return out;
  }
}
