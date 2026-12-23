import 'dart:async';

import '../models/models.dart';
import 'api_client.dart';
import 'auth_service.dart' show AppError;
import 'content_repository.dart';
import 'local_store.dart';

/// Keeps the signed-in student's learning data in step with the shared database, so the Android
/// app and the website show the same results, bookmarks, mistakes, notes and progress.
///
/// Every change is saved on the device first and marked "to upload". Uploads carry the revision
/// they are based on; the server merges when another device changed the same data in between, so
/// nothing is lost. Without a connection the upload waits and is retried with growing pauses;
/// repeating an upload is harmless (results are keyed by their id).
class SyncService {
  SyncService({
    required this.api,
    required this.store,
    required this.content,
    required this.userId,
    this.onRemoteChange,
  });

  final ApiClient api;
  final LocalStore store;
  final ContentRepository content;
  final String userId;

  /// Called after data from the server was written to the device (reload the repositories).
  final Future<void> Function()? onRemoteChange;

  /// Server document kind -> key in the device store.
  static const kinds = ['attempts', 'bookmarks', 'mistakes', 'question_history', 'study'];
  String keyOf(String kind) => '${kind}_$userId';
  String? _kindOf(String storeKey) {
    for (final k in kinds) {
      if (storeKey == keyOf(k)) return k;
    }
    return null;
  }

  String get _stateKey => 'sync_state_$userId';
  Map<String, int> _revisions = {};
  final Set<String> _dirty = {};
  StreamSubscription<String>? _sub;
  Timer? _timer;
  int _failures = 0;
  bool _running = false;
  bool _again = false;
  Completer<void>? _current;
  bool _disposed = false;

  /// Last time everything was uploaded and downloaded successfully.
  DateTime? lastSynced;
  AppError? lastError;
  int get pending => _dirty.length;

  static const _questionRevisionKey = 'question_revision';

  Future<void> start() async {
    final ready = Completer<void>();
    _ready = ready.future;
    // Listen before anything else, so a change saved while the state loads is not missed.
    _sub = store.writes.listen((key) {
      final kind = _kindOf(key);
      if (kind == null) return;
      _dirty.add(kind);
      if (_ready == null) unawaited(_saveState()); // after loading; before, _load saves
      _schedule(const Duration(seconds: 2));
    });
    try {
      await _load();
    } finally {
      _ready = null;
      ready.complete();
    }
    await _saveState();
    await syncNow();
  }

  Future<void>? _ready;

  Future<void> _load() async {
    final st = await store.read(_stateKey);
    if (st is Map) {
      _revisions = (st['revisions'] as Map? ?? const {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
      _dirty.addAll(((st['dirty'] as List?) ?? const []).map((e) => e.toString()));
    } else {
      // First online start on this device: whatever is already here (from the offline version)
      // is uploaded and merged with the account's online data.
      for (final k in kinds) {
        if (await store.read(keyOf(k)) != null) _dirty.add(k);
      }
      await _saveState();
    }
  }

  Future<void> _saveState() => store.writeRaw(_stateKey, {'revisions': _revisions, 'dirty': _dirty.toList()});

  void _schedule(Duration after) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(after, () => unawaited(syncNow()));
  }

  /// Uploads pending changes, then downloads what changed elsewhere. Safe to call at any time.
  Future<void> syncNow() async {
    final ready = _ready;
    if (ready != null) await ready; // the saved sync state must be loaded first
    if (_disposed) return;
    if (_running) {
      _again = true;
      return _current?.future; // finishes after the extra round
    }
    _running = true;
    final done = _current = Completer<void>();
    var changed = false;
    try {
      do {
        _again = false;
        changed = await _push() || changed;
        changed = await _pull() || changed;
        changed = await pullQuestions() || changed;
      } while (_again && !_disposed);
      _failures = 0;
      lastError = null;
      lastSynced = DateTime.now();
      if (_dirty.isNotEmpty) _schedule(const Duration(seconds: 2));
    } catch (e) {
      lastError = e is AppError ? e : AppError('err_unknown', e.toString());
      if (ApiClient.isSignedOut(e)) return; // the auth heartbeat signs the user out
      _failures++;
      // 5 s, 15 s, 45 s, ... up to 10 minutes.
      final seconds = (5 * (1 << (2 * (_failures - 1)).clamp(0, 8))).clamp(5, 600);
      _schedule(Duration(seconds: seconds));
    } finally {
      _running = false;
      if (changed && !_disposed) await onRemoteChange?.call();
      done.complete();
    }
  }

  Future<bool> _push() async {
    var changed = false;
    for (final kind in _dirty.toList()) {
      final data = await store.read(keyOf(kind));
      if (data == null) {
        _dirty.remove(kind);
        continue;
      }
      final res = await api.post('sync/push', {'key': kind, 'base_revision': _revisions[kind] ?? 0, 'data': data});
      _revisions[kind] = (res['revision'] as num).toInt();
      // If the device changed again while uploading, keep it dirty for the next round.
      final now = await store.read(keyOf(kind));
      if (_same(now, data)) {
        _dirty.remove(kind);
        if (res['merged'] == true || !_same(res['data'], data)) {
          await store.writeRaw(keyOf(kind), res['data']);
          changed = true;
        }
      }
      await _saveState();
    }
    return changed;
  }

  Future<bool> _pull() async {
    final res = await api.post('sync/pull', {'known': _revisions});
    final docs = res['docs'];
    var changed = false;
    if (docs is Map) {
      for (final e in docs.entries) {
        final kind = e.key.toString();
        if (!kinds.contains(kind) || e.value is! Map) continue;
        if (_dirty.contains(kind)) continue; // our upload will merge with it
        final doc = Map<String, dynamic>.from(e.value as Map);
        await store.writeRaw(keyOf(kind), doc['data']);
        _revisions[kind] = (doc['revision'] as num).toInt();
        changed = true;
      }
      await _saveState();
    }
    return changed;
  }

  /// Downloads questions that administrators added, changed or removed since the last time.
  Future<bool> pullQuestions() async {
    final since = ((await store.read(_questionRevisionKey)) as num?)?.toInt() ?? 0;
    final res = await api.post('questions/changes', {'since': since});
    final items = (res['items'] as List? ?? const []);
    final deleted = (res['deleted'] as List? ?? const []).map((e) => e.toString()).toList();
    if (items.isNotEmpty) {
      await content.upsertQuestions(items.map((e) => Question.fromJson(Map<String, dynamic>.from(e as Map))));
    }
    for (final id in deleted) {
      await content.deleteQuestion(id);
    }
    final revision = (res['revision'] as num?)?.toInt() ?? since;
    if (revision != since) await store.writeRaw(_questionRevisionKey, revision);
    return items.isNotEmpty || deleted.isNotEmpty;
  }

  static bool _same(Object? a, Object? b) => _canon(a) == _canon(b);
  static String _canon(Object? v) => v is Map
      ? '{${(v.keys.map((k) => k.toString()).toList()..sort()).map((k) => '$k:${_canon(v[k])}').join(',')}}'
      : v is List
      ? '[${v.map(_canon).join(',')}]'
      : '$v';

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_sub?.cancel());
  }
}
