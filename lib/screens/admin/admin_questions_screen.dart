import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/question_io.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../result_screen.dart';

/// Question bank management: search/filter, create/edit with validation and similarity check,
/// delete, bulk import (JSON/CSV, dry-run report with duplicates) and export.
class AdminQuestionsScreen extends StatefulWidget {
  const AdminQuestionsScreen({super.key});

  @override
  State<AdminQuestionsScreen> createState() => _AdminQuestionsScreenState();
}

class _AdminQuestionsScreenState extends State<AdminQuestionsScreen> {
  final _search = TextEditingController();
  String? _subjectId;
  String? _lang;
  Difficulty? _difficulty;
  final List<Question> _items = [];
  bool _loading = false;
  bool _hasMore = true;
  Object? _error;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    _items.clear();
    _hasMore = true;
    await _more();
  }

  Future<void> _more() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await AppScope.read(context).admin!.questions(
            subjectId: _subjectId,
            lang: _lang,
            difficulty: _difficulty,
            search: _search.text,
            offset: _items.length,
          );
      _items.addAll(page);
      _hasMore = page.length == 50;
    } catch (e) {
      _error = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([Question? q]) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => QuestionFormDialog(question: q));
    if (saved == true) await _reload();
  }

  Future<void> _import() async {
    final t = context.tr;
    final state = AppScope.read(context);
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['json', 'csv']);
    if (files.isEmpty || !mounted) return;
    setState(() => _working = true);
    try {
      final file = files.first;
      final content = utf8.decode(await file.readAsBytes());
      final items = QuestionIO.parse(file.name, content);
      final subjects = state.content.subjects.map((s) => s.id).toSet();
      final localErrors = <String>[];
      final valid = <Map<String, dynamic>>[];
      for (var i = 0; i < items.length; i++) {
        final errs = QuestionIO.validate(items[i], subjects: subjects);
        if (errs.isEmpty) {
          valid.add(items[i]);
        } else {
          localErrors.add('#${i + 1}: ${errs.join('; ')}');
        }
      }
      final report = valid.isEmpty ? <String, dynamic>{'inserted': 0, 'duplicates': [], 'invalid': []}
          : await state.admin!.validateImport(valid);
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('import_report')),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(t('import_summary', {
                  'total': items.length,
                  'ok': report['inserted'],
                  'dup': (report['duplicates'] as List).length,
                  'bad': (report['invalid'] as List).length + localErrors.length,
                })),
                const SizedBox(height: 10),
                for (final e in localErrors.take(20)) Text(e, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                for (final e in (report['invalid'] as List).take(20))
                  Text('#${(e['index'] as num) + 1}: ${e['error']}', style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                for (final e in (report['duplicates'] as List).take(20))
                  Text('#${(e['index'] as num) + 1}: ${e['reason']}', style: const TextStyle(color: AppColors.warning, fontSize: 12)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(
              onPressed: (report['inserted'] as num) > 0 ? () => Navigator.pop(ctx, true) : null,
              child: Text(t('import_n', {'n': report['inserted']})),
            ),
          ],
        ),
      );
      if (ok == true) {
        final result = await state.admin!.importQuestions(valid);
        if (mounted) showSnack(context, t('imported_n', {'n': result['inserted']}));
        await _reload();
      }
    } catch (e) {
      if (mounted) showSnack(context, e is FormatException ? e.message : t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _export(String format) async {
    final t = context.tr;
    final state = AppScope.read(context);
    setState(() => _working = true);
    try {
      final items = await state.admin!.exportQuestions(subjectId: _subjectId, lang: _lang);
      final text = format == 'csv' ? QuestionIO.toCsv(items) : const JsonEncoder.withIndent(' ').convert(items);
      final name = 'elanplair_questions_${_subjectId ?? 'all'}_${_lang ?? 'all'}.$format';
      final uri = await FilePicker.saveFile(
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(text)),
        mimeType: format == 'csv' ? 'text/csv' : 'application/json',
      );
      if (mounted && uri != null) showSnack(context, t('exported_n', {'n': items.length}));
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return AppPage(
      title: t('admin_questions'),
      actions: [
        if (_working) const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
        IconButton(tooltip: t('import'), onPressed: _working ? null : _import, icon: const Icon(Icons.upload_file)),
        PopupMenuButton<String>(
          tooltip: t('export'),
          icon: const Icon(Icons.download),
          onSelected: _export,
          itemBuilder: (_) => const [PopupMenuItem(value: 'json', child: Text('JSON')), PopupMenuItem(value: 'csv', child: Text('CSV'))],
        ),
      ],
      floating: FloatingActionButton(backgroundColor: AppColors.purple, onPressed: () => _edit(), child: const Icon(Icons.add)),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) _more();
          return false;
        },
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('search_hint')),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            DropdownButton<String?>(
              value: _subjectId,
              underline: const SizedBox.shrink(),
              dropdownColor: AppColors.navy2,
              items: [
                DropdownMenuItem(value: null, child: Text(t('all_subjects'))),
                for (final s in state.content.subjects) DropdownMenuItem(value: s.id, child: Text(s.title(state.lang))),
              ],
              onChanged: (v) {
                _subjectId = v;
                _reload();
              },
            ),
            DropdownButton<String?>(
              value: _lang,
              underline: const SizedBox.shrink(),
              dropdownColor: AppColors.navy2,
              items: [
                DropdownMenuItem(value: null, child: Text(t('all_languages'))),
                for (final l in const ['kk', 'ru', 'en']) DropdownMenuItem(value: l, child: Text(t('lang_$l'))),
              ],
              onChanged: (v) {
                _lang = v;
                _reload();
              },
            ),
            for (final d in Difficulty.values)
              FilterChip(
                label: Text(t.difficulty(d)),
                selected: _difficulty == d,
                onSelected: (v) {
                  _difficulty = v ? d : null;
                  _reload();
                },
              ),
          ]),
          const SizedBox(height: 8),
          if (_error != null) ErrorView(error: _error!, onRetry: _reload),
          for (final q in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(
                    '${state.content.subject(q.subjectId)?.title(state.lang) ?? q.subjectId} · ${q.lang.toUpperCase()} · ${t.difficulty(q.difficulty)}'
                    '${q.isActive ? '' : ' · ${t('inactive')}'}',
                    style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                  ),
                ),
                QuestionReviewCard(
                  question: q,
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(visualDensity: VisualDensity.compact, onPressed: () => _edit(q), icon: const Icon(Icons.edit_outlined)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        if (!await confirm(context, t('delete_question_confirm'), confirmLabel: t('delete'), danger: true)) return;
                        try {
                          await state.admin!.deleteQuestion(q.id);
                          setState(() => _items.remove(q));
                        } catch (e) {
                          if (context.mounted) showSnack(context, t.error(e), error: true);
                        }
                      },
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    ),
                  ]),
                ),
              ]),
            ),
          if (_loading) const Padding(padding: EdgeInsets.all(24), child: LoadingView()),
          if (!_loading && _items.isEmpty && _error == null) EmptyView(message: t('nothing_found')),
        ]),
      ),
    );
  }
}

class QuestionFormDialog extends StatefulWidget {
  const QuestionFormDialog({super.key, this.question});
  final Question? question;

  @override
  State<QuestionFormDialog> createState() => _QuestionFormDialogState();
}

class _QuestionFormDialogState extends State<QuestionFormDialog> {
  final _form = GlobalKey<FormState>();
  late String _subjectId = widget.question?.subjectId ?? 'mathematics';
  late String? _topicId = widget.question?.topicId;
  late String _lang = widget.question?.lang ?? 'kk';
  late Difficulty _difficulty = widget.question?.difficulty ?? Difficulty.medium;
  late QuestionKind _kind = widget.question?.kind ?? QuestionKind.single;
  late bool _active = widget.question?.isActive ?? true;
  late final _text = TextEditingController(text: widget.question?.text);
  late final _explanation = TextEditingController(text: widget.question?.explanation);
  late final List<TextEditingController> _options = [
    for (final o in (widget.question?.options ?? const ['', '', '', ''])) TextEditingController(text: o),
  ];
  late final Set<int> _correct = {...?widget.question?.correct};
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _similar = const [];

  @override
  void dispose() {
    for (final c in [_text, _explanation, ..._options]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _checkSimilar() async {
    if (_text.text.trim().length < 8) return;
    try {
      final list = await AppScope.read(context).admin!.similar(_text.text.trim(), _subjectId, _lang);
      if (mounted) setState(() => _similar = list.where((s) => s['id'] != widget.question?.id).toList());
    } catch (_) {}
  }

  Future<void> _save() async {
    final t = context.tr;
    if (!_form.currentState!.validate()) return;
    final item = QuestionIO.normalizeItem({
      'subject_id': _subjectId,
      'topic_id': _topicId,
      'lang': _lang,
      'difficulty': _difficulty.name,
      'kind': _kind.name,
      'text': _text.text,
      'options': _options.map((c) => c.text).toList(),
      'correct': (_correct.toList()..sort()),
      'explanation': _explanation.text,
    });
    final errors = QuestionIO.validate(item);
    if (errors.isNotEmpty) {
      setState(() => _error = errors.join('\n'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final q = Question(
        id: widget.question?.id ?? '',
        subjectId: _subjectId,
        topicId: _topicId,
        lang: _lang,
        difficulty: _difficulty,
        kind: _kind,
        text: item['text'] as String,
        options: (item['options'] as List).cast<String>(),
        correct: (item['correct'] as List).cast<int>(),
        explanation: item['explanation'] as String,
        points: _kind == QuestionKind.multiple ? 2 : 1,
        translationGroup: widget.question?.translationGroup,
        isActive: _active,
      );
      await AppScope.read(context).admin!.saveQuestion(q, isNew: widget.question == null);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        final msg = t.error(e);
        setState(() => _error = msg.contains('questions_unique_content') || msg.contains('duplicate') ? t('err_duplicate_question') : msg);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final subject = state.content.subject(_subjectId);
    return AlertDialog(
      title: Text(widget.question == null ? t('new_question') : t('edit_question')),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DropdownButtonFormField<String>(
                initialValue: _subjectId,
                isExpanded: true,
                decoration: InputDecoration(labelText: t('subject')),
                items: [for (final s in state.content.subjects) DropdownMenuItem(value: s.id, child: Text(s.title(state.lang)))],
                onChanged: (v) => setState(() {
                  _subjectId = v!;
                  _topicId = null;
                  final s = state.content.subject(v);
                  if (s != null && !s.languages.contains(_lang)) _lang = s.languages.first;
                }),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _topicId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: t('topic')),
                    items: [
                      DropdownMenuItem(value: null, child: Text(t('no_topic'))),
                      for (final tp in subject?.topics ?? const <Topic>[])
                        DropdownMenuItem(value: tp.id, child: Text(tp.title(state.lang))),
                    ],
                    onChanged: (v) => setState(() => _topicId = v),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 110,
                  child: DropdownButtonFormField<String>(
                    initialValue: _lang,
                    decoration: InputDecoration(labelText: t('language')),
                    items: [
                      for (final l in subject?.languages ?? const ['kk', 'ru', 'en'])
                        DropdownMenuItem(value: l, child: Text(l.toUpperCase())),
                    ],
                    onChanged: (v) => setState(() => _lang = v!),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final d in Difficulty.values)
                  ChoiceChip(label: Text(t.difficulty(d)), selected: _difficulty == d, onSelected: (_) => setState(() => _difficulty = d)),
                ChoiceChip(
                  label: Text(t('kind_single')),
                  selected: _kind == QuestionKind.single,
                  onSelected: (_) => setState(() {
                    _kind = QuestionKind.single;
                    if (_correct.length > 1) _correct.removeAll(_correct.skip(1).toList());
                  }),
                ),
                ChoiceChip(
                  label: Text(t('kind_multiple')),
                  selected: _kind == QuestionKind.multiple,
                  onSelected: (_) => setState(() => _kind = QuestionKind.multiple),
                ),
              ]),
              const SizedBox(height: 10),
              Focus(
                onFocusChange: (f) {
                  if (!f) _checkSimilar();
                },
                child: TextFormField(
                  controller: _text,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(labelText: t('question_text')),
                  validator: (v) => (v == null || v.trim().length < 5) ? t('err_required') : null,
                ),
              ),
              if (_similar.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t('similar_found'), style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700)),
                    for (final s in _similar.take(3))
                      Text('• ${s['text']} (${((s['similarity'] as num) * 100).round()}%)', style: const TextStyle(fontSize: 12)),
                  ]),
                ),
              const SizedBox(height: 10),
              Text(t('options_hint'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              for (var i = 0; i < _options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    Checkbox(
                      value: _correct.contains(i),
                      onChanged: (v) => setState(() {
                        if (_kind == QuestionKind.single) _correct.clear();
                        v == true ? _correct.add(i) : _correct.remove(i);
                      }),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _options[i],
                        decoration: InputDecoration(isDense: true, labelText: '${t('option')} ${String.fromCharCode(65 + i)}'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? t('err_required') : null,
                      ),
                    ),
                    if (_options.length > 2)
                      IconButton(
                        onPressed: () => setState(() {
                          _options.removeAt(i).dispose();
                          final shifted = _correct.where((c) => c != i).map((c) => c > i ? c - 1 : c).toSet();
                          _correct
                            ..clear()
                            ..addAll(shifted);
                        }),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                  ]),
                ),
              if (_options.length < 6)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _options.add(TextEditingController())),
                    icon: const Icon(Icons.add),
                    label: Text(t('add_option')),
                  ),
                ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _explanation,
                minLines: 2,
                maxLines: 6,
                decoration: InputDecoration(labelText: t('explanation')),
                validator: (v) => (v == null || v.trim().length < 10) ? t('err_explanation_short') : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                title: Text(t('active')),
              ),
              if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t('cancel'))),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(t('save')),
        ),
      ],
    );
  }
}
