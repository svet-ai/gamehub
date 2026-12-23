import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../logic/exam_engine.dart';
import '../models/models.dart';
import 'local_store.dart';

typedef AssetLoader = Future<String> Function(String path);

/// Catalog, lessons and the question bank.
/// Fully offline: the bank ships inside the app, and questions that admins add, edit, import or
/// delete on this device are stored locally and merged on top of it.
class ContentRepository {
  ContentRepository({required this.store, AssetLoader? loadAsset})
      : _loadAsset = loadAsset ?? rootBundle.loadString;

  final LocalStore store;
  final AssetLoader _loadAsset;

  List<Subject> subjects = const [];
  List<Combination> combinations = const [];
  Map<String, int> profileFormat = const {'single': 30, 'multiple': 10};
  int examMinutes = 240;
  int examMaxScore = 140;
  List<Lesson> _bundledLessons = const [];

  final Map<String, List<Question>> _bundled = {};

  Future<void> init() async {
    final raw = jsonDecode(await _loadAsset('assets/bank/catalog.json')) as Map<String, dynamic>;
    subjects = (raw['subjects'] as List).map((s) => Subject.fromJson(Map<String, dynamic>.from(s as Map))).toList();
    combinations =
        (raw['combinations'] as List).map((c) => Combination.fromJson(Map<String, dynamic>.from(c as Map))).toList();
    _bundledLessons =
        (raw['lessons'] as List).map((l) => Lesson.fromJson(Map<String, dynamic>.from(l as Map))).toList();
    final exam = raw['exam'] as Map<String, dynamic>? ?? const {};
    examMinutes = (exam['duration_minutes'] as num?)?.toInt() ?? 240;
    examMaxScore = (exam['max_score'] as num?)?.toInt() ?? 140;
    final pf = exam['profile_format'] as Map?;
    if (pf != null) profileFormat = pf.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
  }

  List<Map<String, dynamic>>? _formulas;

  /// Formula collection bundled with the app (assets/study/formulas.json).
  Future<List<Map<String, dynamic>>> formulas() async {
    if (_formulas != null) return _formulas!;
    try {
      final raw = jsonDecode(await _loadAsset('assets/study/formulas.json')) as List;
      return _formulas = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return _formulas = const [];
    }
  }

  List<ChemElement>? _elements;

  /// The 118 chemical elements bundled with the app (assets/study/elements.json).
  Future<List<ChemElement>> elements() async {
    if (_elements != null) return _elements!;
    final raw = jsonDecode(await _loadAsset('assets/study/elements.json')) as List;
    return _elements = raw.map((e) => ChemElement.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  /// All bundled lessons in the language used for each subject.
  List<Lesson> allLessons(String uiLang) => [for (final s in subjects) ...lessons(s.id, uiLang)];

  Subject? subject(String id) {
    for (final s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<Subject> get compulsory => subjects.where((s) => s.kind == SubjectKind.compulsory).toList();
  List<Subject> get profile => subjects.where((s) => s.kind == SubjectKind.profile).toList();

  Future<List<Question>> _bundledFor(String subjectId) async {
    final cached = _bundled[subjectId];
    if (cached != null) return cached;
    try {
      final raw = jsonDecode(await _loadAsset('assets/bank/questions/$subjectId.json')) as List;
      final list = raw.map((q) => Question.fromJson(Map<String, dynamic>.from(q as Map))).toList();
      _bundled[subjectId] = list;
      return list;
    } catch (_) {
      return _bundled[subjectId] = const [];
    }
  }

  // ---------- questions added or edited by admins on this device ----------
  Map<String, Question>? _custom; // id -> question (new or replacing a bundled one)
  Set<String>? _deleted;

  Future<void> _loadCustom() async {
    if (_custom != null) return;
    final raw = await store.read('bank_custom');
    _custom = {
      if (raw is List)
        for (final q in raw) (q as Map)['id'] as String: Question.fromJson(Map<String, dynamic>.from(q)),
    };
    final del = await store.read('bank_deleted');
    _deleted = del is List ? del.map((e) => e.toString()).toSet() : <String>{};
  }

  Future<void> _saveCustom() async {
    await store.write('bank_custom', _custom!.values.map((q) => q.toJson()).toList());
    await store.write('bank_deleted', _deleted!.toList());
  }

  /// Every question of a subject in all languages (bundled + admin changes), including inactive ones.
  Future<List<Question>> allQuestions(String subjectId) async {
    await _loadCustom();
    final byId = <String, Question>{
      for (final q in await _bundledFor(subjectId))
        if (!_deleted!.contains(q.id)) q.id: q,
    };
    for (final q in _custom!.values) {
      if (q.subjectId == subjectId && !_deleted!.contains(q.id)) byId[q.id] = q;
    }
    return byId.values.toList();
  }

  Future<void> upsertQuestions(Iterable<Question> items) async {
    await _loadCustom();
    for (final q in items) {
      _custom![q.id] = q;
      _deleted!.remove(q.id);
    }
    await _saveCustom();
  }

  Future<void> deleteQuestion(String id) async {
    await _loadCustom();
    _custom!.remove(id);
    _deleted!.add(id);
    await _saveCustom();
  }

  /// All active questions for a subject in its content language (bundled + admin-added).
  Future<List<Question>> questions(String subjectId, String uiLang) async {
    final s = subject(subjectId);
    final lang = s?.contentLang(uiLang) ?? uiLang;
    return (await allQuestions(subjectId)).where((q) => q.lang == lang && q.isActive).toList();
  }

  Future<int> questionCount(String subjectId, String uiLang) async => (await questions(subjectId, uiLang)).length;

  List<Lesson> lessons(String subjectId, String uiLang) {
    final s = subject(subjectId);
    final lang = s?.contentLang(uiLang) ?? uiLang;
    return _bundledLessons.where((l) => l.subjectId == subjectId && l.lang == lang).toList();
  }

  Future<Map<String, Question>> questionsById(Iterable<String> ids, String uiLang) async {
    final wanted = ids.toSet();
    final out = <String, Question>{};
    if (wanted.isEmpty) return out;
    for (final s in subjects) {
      for (final q in await allQuestions(s.id)) {
        if (wanted.contains(q.id)) out[q.id] = q;
      }
      if (out.length == wanted.length) break;
    }
    return out;
  }

  /// Full-text search over the questions available on the device.
  Future<List<Question>> search(String query, String uiLang, {String? subjectId, Difficulty? difficulty}) async {
    final needle = normalizeText(query);
    final results = <Question>[];
    for (final s in subjects) {
      if (subjectId != null && s.id != subjectId) continue;
      for (final q in await questions(s.id, uiLang)) {
        if (difficulty != null && q.difficulty != difficulty) continue;
        if (needle.isEmpty || normalizeText('${q.text} ${q.options.join(' ')}').contains(needle)) {
          results.add(q);
        }
        if (results.length >= 300) return results;
      }
    }
    return results;
  }
}
