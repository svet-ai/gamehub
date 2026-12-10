import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/exam_engine.dart';
import '../models/models.dart';
import 'local_store.dart';

typedef AssetLoader = Future<String> Function(String path);

/// Catalog, lessons and the question bank.
/// Offline-first: the starter bank ships inside the app; the full bank is downloaded per subject and
/// language, cached on the device and merged on top of the bundled questions.
class ContentRepository {
  ContentRepository({required this.store, this.client, AssetLoader? loadAsset})
      : _loadAsset = loadAsset ?? rootBundle.loadString;

  final LocalStore store;
  final SupabaseClient? client;
  final AssetLoader _loadAsset;

  List<Subject> subjects = const [];
  List<Combination> combinations = const [];
  Map<String, int> profileFormat = const {'single': 30, 'multiple': 10};
  int examMinutes = 240;
  int examMaxScore = 140;
  List<Lesson> _bundledLessons = const [];
  List<Lesson> _remoteLessons = const [];

  final Map<String, List<Question>> _bundled = {};
  final Map<String, List<Question>> _cache = {}; // key: subject|lang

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
    final cachedLessons = await store.read('lessons_cache');
    if (cachedLessons is List) {
      _remoteLessons = cachedLessons.map((l) => Lesson.fromJson(Map<String, dynamic>.from(l as Map))).toList();
    }
  }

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

  Future<List<Question>> _cachedFor(String subjectId, String lang) async {
    final key = '$subjectId|$lang';
    final mem = _cache[key];
    if (mem != null) return mem;
    final raw = await store.read('bank_${subjectId}_$lang');
    final list = raw is Map && raw['items'] is List
        ? (raw['items'] as List).map((q) => Question.fromJson(Map<String, dynamic>.from(q as Map))).toList()
        : <Question>[];
    return _cache[key] = list;
  }

  /// All active questions for a subject in its content language (bundled + downloaded).
  Future<List<Question>> questions(String subjectId, String uiLang) async {
    final s = subject(subjectId);
    final lang = s?.contentLang(uiLang) ?? uiLang;
    final byId = <String, Question>{};
    for (final q in await _bundledFor(subjectId)) {
      if (q.lang == lang) byId[q.id] = q;
    }
    for (final q in await _cachedFor(subjectId, lang)) {
      byId[q.id] = q;
    }
    return byId.values.where((q) => q.isActive).toList();
  }

  Future<int> questionCount(String subjectId, String uiLang) async => (await questions(subjectId, uiLang)).length;

  /// Downloads the subject's question bank for offline use (paged, up to any size).
  Future<int> refreshSubject(String subjectId, String uiLang, {bool force = false}) async {
    final c = client;
    if (c == null) return 0;
    final s = subject(subjectId);
    final lang = s?.contentLang(uiLang) ?? uiLang;
    final meta = await store.read('bank_${subjectId}_$lang');
    if (!force && meta is Map && meta['fetched_at'] != null) {
      final at = DateTime.tryParse(meta['fetched_at'] as String);
      if (at != null && DateTime.now().difference(at).inHours < 6) return (meta['items'] as List).length;
    }
    const page = 1000;
    final items = <Question>[];
    for (var from = 0;; from += page) {
      final rows = await c
          .from('questions')
          .select('id, subject_id, topic_id, lang, difficulty, kind, text, options, correct, explanation, points, '
              'translation_group, is_active')
          .eq('subject_id', subjectId)
          .eq('lang', lang)
          .order('id')
          .range(from, from + page - 1);
      items.addAll(rows.map((r) => Question.fromJson(r)));
      if (rows.length < page) break;
    }
    _cache['$subjectId|$lang'] = items;
    await store.write('bank_${subjectId}_$lang', {
      'fetched_at': DateTime.now().toIso8601String(),
      'items': items.map((q) => q.toJson()).toList(),
    });
    return items.length;
  }

  Future<void> refreshLessons() async {
    final c = client;
    if (c == null) return;
    final rows = await c.from('lessons').select().order('sort_order');
    _remoteLessons = rows.map((r) => Lesson.fromJson(r)).toList();
    await store.write('lessons_cache', rows);
  }

  List<Lesson> lessons(String subjectId, String uiLang) {
    final s = subject(subjectId);
    final lang = s?.contentLang(uiLang) ?? uiLang;
    final source = _remoteLessons.isNotEmpty ? _remoteLessons : _bundledLessons;
    return source.where((l) => l.subjectId == subjectId && l.lang == lang).toList();
  }

  Future<Map<String, Question>> questionsById(Iterable<String> ids, String uiLang) async {
    final wanted = ids.toSet();
    final out = <String, Question>{};
    if (wanted.isEmpty) return out;
    for (final s in subjects) {
      for (final lang in s.languages) {
        for (final q in [...await _bundledFor(s.id), ...await _cachedFor(s.id, lang)]) {
          if (wanted.contains(q.id)) out[q.id] = q;
        }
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
