import 'package:supabase_flutter/supabase_flutter.dart';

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

/// The student's learning data. Everything is written locally first (works offline) and synchronised
/// with Supabase when a connection is available. Attempt ids are generated on the device, and the
/// server `submit_attempt` RPC is idempotent, so retries never duplicate results.
class ProgressRepository {
  ProgressRepository({required this.store, required this.userId, this.client});

  final LocalStore store;
  final String userId;
  final SupabaseClient? client;

  List<Attempt> attempts = [];
  Set<String> bookmarks = {};
  Set<String> _pendingBookmarkAdds = {};
  Set<String> _pendingBookmarkRemoves = {};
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
      _pendingBookmarkAdds = ((b['add'] as List?) ?? const []).map((e) => e.toString()).toSet();
      _pendingBookmarkRemoves = ((b['remove'] as List?) ?? const []).map((e) => e.toString()).toSet();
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
  Future<void> _saveBookmarks() => store.write(_bookmarksKey, {
        'ids': bookmarks.toList(),
        'add': _pendingBookmarkAdds.toList(),
        'remove': _pendingBookmarkRemoves.toList(),
      });
  Future<void> _saveMistakes() => store.write(_mistakesKey, mistakes.values.map((m) => m.toJson()).toList());

  int get pendingSync => attempts.where((a) => !a.synced).length;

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
    await sync();
  }

  Future<void> resolveMistake(String questionId) async {
    final m = mistakes[questionId];
    if (m == null) return;
    mistakes[questionId] = MistakeEntry(m.questionId, m.subjectId, m.wrongCount, m.lastWrongAt, true);
    await _saveMistakes();
    try {
      await client?.from('mistakes').update({'resolved': true}).eq('user_id', userId).eq('question_id', questionId);
    } catch (_) {/* retried by next pull */}
  }

  List<MistakeEntry> get openMistakes =>
      mistakes.values.where((m) => !m.resolved).toList()..sort((a, b) => b.lastWrongAt.compareTo(a.lastWrongAt));

  bool isBookmarked(String id) => bookmarks.contains(id);

  Future<void> toggleBookmark(String id) async {
    if (bookmarks.remove(id)) {
      _pendingBookmarkAdds.remove(id);
      _pendingBookmarkRemoves.add(id);
    } else {
      bookmarks.add(id);
      _pendingBookmarkRemoves.remove(id);
      _pendingBookmarkAdds.add(id);
    }
    await _saveBookmarks();
    await _syncBookmarks();
  }

  /// Push local changes, then pull the server state. Safe to call often; errors mean "try later".
  Future<bool> sync() async {
    final c = client;
    if (c == null) return false;
    try {
      for (var i = 0; i < attempts.length; i++) {
        final a = attempts[i];
        if (a.synced) continue;
        final payload = a.toJson()..remove('synced');
        payload['answers'] = a.answers
            .map((r) => {'question_id': r.questionId, 'selected': r.selected, 'time_seconds': r.timeSeconds})
            .toList();
        await c.rpc('submit_attempt', params: {'p': payload});
        attempts[i] = a.copyWith(synced: true);
      }
      await _saveAttempts();
      await _syncBookmarks();
      await _pull();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _syncBookmarks() async {
    final c = client;
    if (c == null) return;
    try {
      for (final id in _pendingBookmarkAdds.toList()) {
        await c.from('bookmarks').upsert({'user_id': userId, 'question_id': id});
        _pendingBookmarkAdds.remove(id);
      }
      for (final id in _pendingBookmarkRemoves.toList()) {
        await c.from('bookmarks').delete().eq('user_id', userId).eq('question_id', id);
        _pendingBookmarkRemoves.remove(id);
      }
      await _saveBookmarks();
    } catch (_) {/* offline: keep pending */}
  }

  Future<void> _pull() async {
    final c = client!;
    final rows = await c
        .from('test_attempts')
        .select('id, mode, lang, subject_ids, combination_id, started_at, finished_at, duration_seconds, '
            'attempt_answers(question_id, subject_id, selected, is_correct, points_earned, time_seconds)')
        .eq('user_id', userId)
        .order('finished_at', ascending: false)
        .limit(300);
    final known = attempts.map((a) => a.id).toSet();
    for (final r in rows) {
      if (known.contains(r['id'])) continue;
      final answers = ((r['attempt_answers'] as List?) ?? const []).map((x) {
        final m = Map<String, dynamic>.from(x as Map);
        final pts = (m['points_earned'] as num?)?.toInt() ?? 0;
        final selected = ((m['selected'] as List?) ?? const []).map((e) => (e as num).toInt()).toList();
        return AnswerRecord(
          questionId: m['question_id'] as String,
          subjectId: m['subject_id'] as String,
          selected: selected,
          isCorrect: m['is_correct'] as bool? ?? false,
          points: pts,
          maxPoints: pts > 1 || selected.length > 1 ? 2 : 1,
          timeSeconds: (m['time_seconds'] as num?)?.toInt() ?? 0,
        );
      }).toList();
      attempts.add(Attempt(
        id: r['id'] as String,
        mode: TestMode.values.byName(r['mode'] as String),
        lang: r['lang'] as String? ?? 'kk',
        subjectIds: ((r['subject_ids'] as List?) ?? const []).map((e) => e.toString()).toList(),
        combinationId: r['combination_id'] as String?,
        startedAt: DateTime.parse(r['started_at'] as String).toLocal(),
        finishedAt: DateTime.parse(r['finished_at'] as String).toLocal(),
        durationSeconds: (r['duration_seconds'] as num?)?.toInt() ?? 0,
        answers: answers,
        synced: true,
      ));
    }
    attempts.sort((x, y) => y.finishedAt.compareTo(x.finishedAt));
    await _saveAttempts();

    final bm = await c.from('bookmarks').select('question_id').eq('user_id', userId);
    bookmarks = {
      ...bm.map((e) => e['question_id'] as String),
      ..._pendingBookmarkAdds,
    }..removeAll(_pendingBookmarkRemoves);
    await _saveBookmarks();

    final ms = await c.from('mistakes').select().eq('user_id', userId);
    for (final m in ms) {
      mistakes[m['question_id'] as String] = MistakeEntry.fromJson(m);
    }
    await _saveMistakes();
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
