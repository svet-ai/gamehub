import '../logic/exam_engine.dart';
import '../models/models.dart';
import 'local_store.dart';

/// When this user last saw each question. Used by [ExamEngine] for the 7-day rotation rule.
///
/// The key is the question's translation group (or its id), so the same question in another
/// language counts as already seen. History is saved on the device per user, so it survives
/// logout, app restarts and updates.
class QuestionHistory {
  QuestionHistory({required this.store, required this.userId});

  static const window = Duration(days: 7);

  final LocalStore store;
  final String userId;

  final Map<String, DateTime> lastSeen = {};
  bool _dirty = false;

  String get _key => 'question_history_$userId';

  static String keyOf(Question q) => ExamEngine.rotationKey(q);

  Future<void> load() async {
    final raw = await store.read(_key);
    if (raw is! Map) return;
    final seen = raw['seen'];
    if (seen is Map) {
      seen.forEach((k, v) {
        final t = DateTime.tryParse(v.toString());
        if (t != null) lastSeen[k.toString()] = t;
      });
    }
  }

  /// Records that [q] was shown now. Call [save] (or [sync]) afterwards to persist.
  void markSeen(Question q, [DateTime? at]) {
    final now = (at ?? DateTime.now()).toUtc();
    final k = keyOf(q);
    final prev = lastSeen[k];
    if (prev == null || now.isAfter(prev)) lastSeen[k] = now;
    _dirty = true;
  }

  DateTime? seenAt(Question q) => lastSeen[keyOf(q)];

  /// True when [q] was shown within the last 7 days and must not be shown again yet.
  bool isBlocked(Question q, DateTime now) {
    final t = seenAt(q);
    return t != null && now.toUtc().difference(t) < window;
  }

  Future<void> save() async {
    if (!_dirty) return;
    await store.write(_key, {
      'seen': lastSeen.map((k, v) => MapEntry(k, v.toIso8601String())),
    });
    _dirty = false;
  }
}
