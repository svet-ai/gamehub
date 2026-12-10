import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/exam_engine.dart';
import '../models/models.dart';
import 'local_store.dart';

/// When this user last saw each question. Used by [ExamEngine] for the 7-day rotation rule.
///
/// The key is the question's translation group (or its id), so the same question in another
/// language counts as already seen. History is saved on the device per user and synchronised with
/// the `question_history` table, so it survives logout, app restarts, reinstalls and updates.
class QuestionHistory {
  QuestionHistory({required this.store, required this.userId, this.client});

  static const window = Duration(days: 7);

  final LocalStore store;
  final String userId;
  final SupabaseClient? client;

  final Map<String, DateTime> lastSeen = {};
  final Map<String, DateTime> _pending = {}; // question id -> seen at, not yet on the server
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
    final pending = raw['pending'];
    if (pending is Map) {
      pending.forEach((k, v) {
        final t = DateTime.tryParse(v.toString());
        if (t != null) _pending[k.toString()] = t;
      });
    }
  }

  /// Records that [q] was shown now. Call [save] (or [sync]) afterwards to persist.
  void markSeen(Question q, [DateTime? at]) {
    final now = (at ?? DateTime.now()).toUtc();
    final k = keyOf(q);
    final prev = lastSeen[k];
    if (prev == null || now.isAfter(prev)) lastSeen[k] = now;
    _pending[q.id] = now;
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
      'pending': _pending.map((k, v) => MapEntry(k, v.toIso8601String())),
    });
    _dirty = false;
  }

  /// Uploads views made on this device, then downloads the full history (other devices, reinstall).
  Future<void> sync() async {
    final c = client;
    if (c == null) return;
    try {
      if (_pending.isNotEmpty) {
        final items = _pending.entries
            .map((e) => {'question_id': e.key, 'seen_at': e.value.toIso8601String()})
            .toList();
        for (var i = 0; i < items.length; i += 500) {
          await c.rpc('record_question_views',
              params: {'p_items': items.sublist(i, i + 500 > items.length ? items.length : i + 500)});
        }
        _pending.clear();
        _dirty = true;
      }
      const page = 1000;
      for (var from = 0;; from += page) {
        final rows = await c
            .from('question_history')
            .select('question_key, last_seen_at')
            .eq('user_id', userId)
            .order('question_key')
            .range(from, from + page - 1);
        for (final r in rows) {
          final k = r['question_key'] as String;
          final t = DateTime.parse(r['last_seen_at'] as String).toUtc();
          final prev = lastSeen[k];
          if (prev == null || t.isAfter(prev)) {
            lastSeen[k] = t;
            _dirty = true;
          }
        }
        if (rows.length < page) break;
      }
    } catch (_) {
      // offline: pending views stay queued
    } finally {
      await save();
    }
  }
}
