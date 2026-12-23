import '../logic/exam_engine.dart' show newUuid;
import '../logic/study_logic.dart';
import 'local_store.dart';

/// Per-user data of the offline study tools: notes, study sessions, calendar plans, flashcards,
/// daily challenges, the UNT date, mind-map additions, library favourites, saved custom tests,
/// speed-mode records and arena matches. Stored on the device as `study_<userId>` and kept after
/// logout and app updates.
class StudyRepository {
  StudyRepository({required this.store, required this.userId});

  final LocalStore store;
  final String userId;

  String get key => 'study_$userId';

  Map<String, dynamic> _d = {};

  Future<void> load() async {
    final raw = await store.read(key);
    _d = raw is Map ? Map<String, dynamic>.from(raw) : {};
  }

  Future<void> _save() => store.write(key, _d);

  List<Map<String, dynamic>> _list(String k) {
    final v = _d[k];
    if (v is List) {
      final l = v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _d[k] = l;
      return l;
    }
    final l = <Map<String, dynamic>>[];
    _d[k] = l;
    return l;
  }

  Map<String, dynamic> _map(String k) {
    final v = _d[k];
    if (v is Map<String, dynamic>) return v;
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    _d[k] = m;
    return m;
  }

  static String _now() => DateTime.now().toUtc().toIso8601String();

  // ---------------- UNT countdown ----------------

  DateTime? get examDate => DateTime.tryParse(_d['exam_date']?.toString() ?? '');

  Future<void> setExamDate(DateTime? date) async {
    if (date == null) {
      _d.remove('exam_date');
    } else {
      _d['exam_date'] = date.toIso8601String();
    }
    await _save();
  }

  // ---------------- personal notes ----------------

  List<Map<String, dynamic>> get notes =>
      _list('notes')..sort((a, b) => (b['updated_at'] as String).compareTo(a['updated_at'] as String));

  Future<Map<String, dynamic>> saveNote({
    String? id,
    required String title,
    required String body,
    String? subjectId,
    String? questionId,
  }) async {
    final list = _list('notes');
    final existing = id == null ? null : list.where((n) => n['id'] == id).firstOrNull;
    final note = existing ?? <String, dynamic>{'id': newUuid(), 'created_at': _now()};
    note
      ..['title'] = title.trim()
      ..['body'] = body.trim()
      ..['subject_id'] = subjectId
      ..['question_id'] = questionId
      ..['updated_at'] = _now();
    if (existing == null) list.add(note);
    await _save();
    return note;
  }

  Future<void> deleteNote(String id) async {
    _list('notes').removeWhere((n) => n['id'] == id);
    await _save();
  }

  Map<String, dynamic>? noteForQuestion(String questionId) =>
      _list('notes').where((n) => n['question_id'] == questionId).firstOrNull;

  // ---------------- study tracker ----------------

  int get dailyGoalMinutes => (_d['daily_goal_minutes'] as num?)?.toInt() ?? 60;

  Future<void> setDailyGoal(int minutes) async {
    _d['daily_goal_minutes'] = minutes.clamp(5, 600);
    await _save();
  }

  List<Map<String, dynamic>> get sessions => _list('sessions');

  /// A timed study session (stopwatch) of [seconds], optionally for one subject.
  Future<void> addSession(DateTime start, int seconds, {String? subjectId}) async {
    if (seconds <= 0) return;
    _list('sessions').add({'start': start.toUtc().toIso8601String(), 'seconds': seconds, 'subject_id': subjectId});
    await _save();
  }

  /// Manual study seconds per day key.
  Map<String, int> get sessionSecondsByDay {
    final out = <String, int>{};
    for (final s in sessions) {
      final t = DateTime.tryParse(s['start'].toString());
      if (t == null) continue;
      final k = StudyLogic.dayKey(t);
      out[k] = (out[k] ?? 0) + ((s['seconds'] as num?)?.toInt() ?? 0);
    }
    return out;
  }

  int sessionSecondsBetween(DateTime from, DateTime to) {
    var sum = 0;
    for (final s in sessions) {
      final t = DateTime.tryParse(s['start'].toString())?.toLocal();
      if (t == null || t.isBefore(from) || !t.isBefore(to)) continue;
      sum += (s['seconds'] as num?)?.toInt() ?? 0;
    }
    return sum;
  }

  // ---------------- study calendar ----------------

  List<Map<String, dynamic>> plansOn(String dayKey) => _list('plans').where((p) => p['date'] == dayKey).toList();

  Set<String> get plannedDays => {for (final p in _list('plans')) p['date'] as String};

  Future<void> addPlan(String dayKey, String title, {String? subjectId}) async {
    _list('plans')
        .add({'id': newUuid(), 'date': dayKey, 'title': title.trim(), 'subject_id': subjectId, 'done': false});
    await _save();
  }

  Future<void> togglePlan(String id) async {
    for (final p in _list('plans')) {
      if (p['id'] == id) p['done'] = !(p['done'] as bool? ?? false);
    }
    await _save();
  }

  Future<void> deletePlan(String id) async {
    _list('plans').removeWhere((p) => p['id'] == id);
    await _save();
  }

  // ---------------- flashcards ----------------

  Map<String, dynamic> get _cards => _map('cards');

  int boxOf(String cardId) => ((_cards[cardId] as Map?)?['box'] as num?)?.toInt() ?? 0;

  bool isDue(String cardId, DateTime now) {
    final c = _cards[cardId] as Map?;
    if (c == null) return true;
    final due = DateTime.tryParse(c['due'].toString());
    return due == null || !due.isAfter(now);
  }

  Future<void> reviewCard(String cardId, bool known, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    final box = StudyLogic.nextBox(boxOf(cardId), known);
    _cards[cardId] = {'box': box, 'due': StudyLogic.nextDue(box, t).toIso8601String()};
    await _save();
  }

  List<Map<String, dynamic>> get customCards => _list('custom_cards');

  Future<void> addCustomCard(String subjectId, String front, String back) async {
    _list('custom_cards')
        .add({'id': 'custom-${newUuid()}', 'subject_id': subjectId, 'front': front.trim(), 'back': back.trim()});
    await _save();
  }

  Future<void> deleteCustomCard(String id) async {
    _list('custom_cards').removeWhere((c) => c['id'] == id);
    _cards.remove(id);
    await _save();
  }

  // ---------------- daily challenge ----------------

  Map<String, dynamic> get _daily => _map('daily');

  Map<String, dynamic>? dailyResult(String dayKey) => (_daily[dayKey] as Map?)?.cast<String, dynamic>();

  Future<void> saveDaily(String dayKey, int correct, int total) async {
    _daily[dayKey] = {'correct': correct, 'total': total};
    await _save();
  }

  Set<String> get dailyDays => _daily.keys.toSet();

  // ---------------- library & formulas ----------------

  Set<String> _set(String k) => ((_d[k] as List?) ?? const []).map((e) => e.toString()).toSet();

  Set<String> get favorites => _set('favorites');
  Set<String> get readItems => _set('read');

  Future<void> toggleFavorite(String id) async {
    final f = favorites;
    if (!f.remove(id)) f.add(id);
    _d['favorites'] = f.toList();
    await _save();
  }

  Future<void> markRead(String id) async {
    final r = readItems..add(id);
    _d['read'] = r.toList();
    await _save();
  }

  // ---------------- mind maps ----------------

  List<Map<String, dynamic>> mindNodes(String subjectId) =>
      _list('mind_nodes').where((n) => n['subject_id'] == subjectId).toList();

  Future<void> addMindNode(String subjectId, String parentId, String text) async {
    _list('mind_nodes')
        .add({'id': 'mine-${newUuid()}', 'subject_id': subjectId, 'parent': parentId, 'text': text.trim()});
    await _save();
  }

  Future<void> deleteMindNode(String id) async {
    final nodes = _list('mind_nodes');
    final remove = <String>{id};
    var grew = true;
    while (grew) {
      grew = false;
      for (final n in nodes) {
        if (remove.contains(n['parent']) && remove.add(n['id'] as String)) grew = true;
      }
    }
    nodes.removeWhere((n) => remove.contains(n['id']));
    await _save();
  }

  // ---------------- custom test templates ----------------

  List<Map<String, dynamic>> get testTemplates => _list('test_templates');

  Future<void> saveTemplate(String name, Map<String, dynamic> config) async {
    final list = _list('test_templates')..removeWhere((t) => t['name'] == name.trim());
    list.add({'id': newUuid(), 'name': name.trim(), 'config': config});
    await _save();
  }

  Future<void> deleteTemplate(String id) async {
    _list('test_templates').removeWhere((t) => t['id'] == id);
    await _save();
  }

  // ---------------- speed mode ----------------

  int speedBest(String subjectId) => ((_map('speed_best')[subjectId]) as num?)?.toInt() ?? 0;

  /// Saves [score] and returns true when it is a new record.
  Future<bool> saveSpeed(String subjectId, int score) async {
    if (score <= speedBest(subjectId)) return false;
    _map('speed_best')[subjectId] = score;
    await _save();
    return true;
  }

  // ---------------- mistakes notebook notes ----------------

  String? mistakeNote(String questionId) => _map('mistake_notes')[questionId] as String?;

  Future<void> setMistakeNote(String questionId, String text) async {
    final m = _map('mistake_notes');
    if (text.trim().isEmpty) {
      m.remove(questionId);
    } else {
      m[questionId] = text.trim();
    }
    await _save();
  }

  // ---------------- arena ----------------

  List<Map<String, dynamic>> get arenaMatches => _list('arena');

  Future<void> saveArena(Map<String, dynamic> match) async {
    final list = _list('arena')..add({...match, 'at': _now()});
    if (list.length > 100) list.removeRange(0, list.length - 100);
    await _save();
  }

  // ---------------- calculator ----------------

  static const calcHistoryLimit = 50;

  /// Calculator history, newest first: {expression, result, at}.
  List<Map<String, dynamic>> get calcHistory => _list('calc_history');

  Future<void> addCalc(String expression, String result) async {
    final list = _list('calc_history')..insert(0, {'expression': expression, 'result': result, 'at': _now()});
    if (list.length > calcHistoryLimit) list.removeRange(calcHistoryLimit, list.length);
    await _save();
  }

  Future<void> clearCalcHistory() async {
    _list('calc_history').clear();
    await _save();
  }
}
