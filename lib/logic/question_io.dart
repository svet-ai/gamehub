import 'dart:convert';

import 'exam_engine.dart';

/// Import/export formats for the question bank (same formats as tools/question_bank.py).
///
/// JSON: an array of objects
///   {subject_id, topic_id?, lang, difficulty, kind, text, options[], correct[] (0-based), explanation, points?}
/// CSV (UTF-8, header row):
///   subject_id,topic_id,lang,difficulty,kind,text,option_1..option_6,correct,explanation
///   where `correct` is 1-based, e.g. `2` or `1;3`.
class QuestionIO {
  static const csvHeader = [
    'subject_id', 'topic_id', 'lang', 'difficulty', 'kind', 'text',
    'option_1', 'option_2', 'option_3', 'option_4', 'option_5', 'option_6', 'correct', 'explanation',
  ];

  static List<Map<String, dynamic>> parse(String fileName, String content) {
    final text = content.startsWith('﻿') ? content.substring(1) : content;
    if (fileName.toLowerCase().endsWith('.csv')) return parseCsv(text);
    final decoded = jsonDecode(text);
    if (decoded is! List) throw const FormatException('JSON must be an array of questions');
    return decoded.map((e) => normalizeItem(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Map<String, dynamic> normalizeItem(Map<String, dynamic> m) {
    final correct = ((m['correct'] as List?) ?? const []).map((e) => (e as num).toInt()).toList();
    final kind = (m['kind'] as String?) ?? (correct.length > 1 ? 'multiple' : 'single');
    return {
      'subject_id': (m['subject_id'] ?? '').toString().trim(),
      'topic_id': (m['topic_id']?.toString().trim().isEmpty ?? true) ? null : m['topic_id'].toString().trim(),
      'lang': (m['lang'] ?? '').toString().trim(),
      'difficulty': (m['difficulty'] ?? 'medium').toString().trim(),
      'kind': kind,
      'text': (m['text'] ?? '').toString().trim(),
      'options': ((m['options'] as List?) ?? const []).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList(),
      'correct': correct,
      'explanation': (m['explanation'] ?? '').toString().trim(),
      'points': (m['points'] as num?)?.toInt() ?? (kind == 'multiple' ? 2 : 1),
      if (m['translation_group'] != null) 'translation_group': m['translation_group'],
    };
  }

  static List<Map<String, dynamic>> parseCsv(String content) {
    final rows = _csvRows(content);
    if (rows.isEmpty) return const [];
    final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
    final out = <Map<String, dynamic>>[];
    for (final r in rows.skip(1)) {
      if (r.every((c) => c.trim().isEmpty)) continue;
      String col(String name) {
        final i = header.indexOf(name);
        return i < 0 || i >= r.length ? '' : r[i].trim();
      }

      final options = [for (var i = 1; i <= 6; i++) col('option_$i')].where((o) => o.isNotEmpty).toList();
      final correct = col('correct')
          .split(RegExp(r'[;, ]+'))
          .where((s) => s.isNotEmpty)
          .map((s) => (int.tryParse(s) ?? 0) - 1)
          .toList();
      out.add(normalizeItem({
        'subject_id': col('subject_id'),
        'topic_id': col('topic_id'),
        'lang': col('lang'),
        'difficulty': col('difficulty').isEmpty ? 'medium' : col('difficulty'),
        'kind': col('kind').isEmpty ? null : col('kind'),
        'text': col('text'),
        'options': options,
        'correct': correct,
        'explanation': col('explanation'),
      }));
    }
    return out;
  }

  /// RFC 4180-style CSV reader (quoted fields, escaped quotes, newlines inside quotes).
  static List<List<String>> _csvRows(String s) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < s.length && s[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        row.add(field.toString());
        field.clear();
      } else if (ch == '\n' || ch == '\r') {
        if (ch == '\r' && i + 1 < s.length && s[i + 1] == '\n') i++;
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
      } else {
        field.write(ch);
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }

  static String _csvCell(Object? v) {
    final s = v?.toString() ?? '';
    return RegExp(r'[",\n\r]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  static String toCsv(List<Map<String, dynamic>> items) {
    final b = StringBuffer('${csvHeader.join(',')}\n');
    for (final q in items) {
      final opts = ((q['options'] as List?) ?? const []).map((e) => e.toString()).toList();
      final cells = [
        q['subject_id'], q['topic_id'], q['lang'], q['difficulty'], q['kind'], q['text'],
        for (var i = 0; i < 6; i++) i < opts.length ? opts[i] : '',
        ((q['correct'] as List?) ?? const []).map((c) => (c as num).toInt() + 1).join(';'),
        q['explanation'],
      ];
      b.writeln(cells.map(_csvCell).join(','));
    }
    return b.toString();
  }

  /// Client-side checks that mirror the database trigger, so problems are shown before uploading.
  static List<String> validate(Map<String, dynamic> q, {Set<String>? subjects, Set<String>? langs}) {
    final errors = <String>[];
    final opts = (q['options'] as List).cast<String>();
    final correct = (q['correct'] as List).cast<int>();
    if (subjects != null && !subjects.contains(q['subject_id'])) errors.add('unknown subject ${q['subject_id']}');
    if (!(langs ?? const {'kk', 'ru', 'en'}).contains(q['lang'])) errors.add('invalid lang ${q['lang']}');
    if (!const ['easy', 'medium', 'advanced'].contains(q['difficulty'])) errors.add('invalid difficulty');
    if ((q['text'] as String).length < 5) errors.add('text too short');
    if ((q['explanation'] as String).length < 10) errors.add('explanation too short');
    if (opts.length < 2 || opts.length > 6) errors.add('needs 2-6 options');
    if (opts.toSet().length != opts.length) errors.add('options must be unique');
    if (correct.isEmpty || correct.any((c) => c < 0 || c >= opts.length)) errors.add('correct answer out of range');
    if (q['kind'] == 'single' && correct.length != 1) errors.add('single question needs exactly one answer');
    if (q['kind'] == 'multiple' && correct.length < 2) errors.add('multiple question needs 2+ answers');
    return errors;
  }

  /// Duplicate key: normalised text + sorted normalised options (option order ignored).
  static String duplicateKey(Map<String, dynamic> q) {
    final opts = ((q['options'] as List?) ?? const []).map((o) => normalizeText(o.toString())).toList()..sort();
    return '${q['subject_id']}|${q['lang']}|${normalizeText(q['text'].toString())}|${opts.join('|')}';
  }
}
