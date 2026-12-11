import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/exam_engine.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../quiz_screen.dart';

/// Custom test builder: several subjects with their own question counts, difficulty, question
/// type, timer and feedback mode. Configurations can be saved as templates.
class CustomTestScreen extends StatefulWidget {
  const CustomTestScreen({super.key});

  @override
  State<CustomTestScreen> createState() => _CustomTestScreenState();
}

class _CustomTestScreenState extends State<CustomTestScreen> {
  final Map<String, int> _counts = {};
  Difficulty? _difficulty;
  QuestionKind? _kind;
  int _minutes = 0;
  bool _feedback = true;
  bool _busy = false;

  Map<String, dynamic> get _config => {
    'counts': _counts,
    'difficulty': _difficulty?.name,
    'kind': _kind?.name,
    'minutes': _minutes,
    'feedback': _feedback,
  };

  void _apply(Map<String, dynamic> c) => setState(() {
    _counts
      ..clear()
      ..addAll(((c['counts'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt())));
    _difficulty = c['difficulty'] == null ? null : Difficulty.values.byName(c['difficulty'] as String);
    _kind = c['kind'] == null ? null : QuestionKind.values.byName(c['kind'] as String);
    _minutes = (c['minutes'] as num?)?.toInt() ?? 0;
    _feedback = c['feedback'] as bool? ?? true;
  });

  Future<void> _start() async {
    final t = context.tr;
    final state = AppScope.read(context);
    setState(() => _busy = true);
    final engine = ExamEngine();
    final sections = <QuizSection>[];
    var short = false;
    for (final e in _counts.entries) {
      final s = state.content.subject(e.key);
      if (s == null || e.value <= 0) continue;
      final pool = await state.content.questions(s.id, state.lang);
      final picked = engine.pick(
        pool,
        count: e.value,
        difficulty: _difficulty,
        kind: _kind,
        lastSeen: state.history?.lastSeen,
      );
      if (picked.length < e.value) short = true;
      if (picked.isNotEmpty) sections.add(QuizSection(s, picked));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (sections.isEmpty) {
      showSnack(context, t('no_questions_filter'), error: true);
      return;
    }
    if (short) showSnack(context, t('custom_fewer'));
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          sections: sections,
          mode: TestMode.custom,
          lang: state.lang,
          instantFeedback: _feedback,
          timeLimitSeconds: _minutes > 0 ? _minutes * 60 : null,
        ),
      ),
    );
  }

  Future<void> _saveTemplate() async {
    final t = context.tr;
    final state = AppScope.read(context);
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('template_save')),
        content: TextField(
          controller: name,
          decoration: InputDecoration(labelText: t('template_name')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
        ],
      ),
    );
    final text = name.text.trim();
    name.dispose();
    if (ok != true || text.isEmpty) return;
    await state.study?.saveTemplate(text, _config);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final total = _counts.values.fold<int>(0, (a, b) => a + b);
    final templates = state.study?.testTemplates ?? const [];
    return AppPage(
      title: t('custom_test'),
      actions: [
        IconButton(
          tooltip: t('template_save'),
          onPressed: total == 0 ? null : _saveTemplate,
          icon: const Icon(Icons.save_outlined),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (templates.isNotEmpty) ...[
            SectionHeader(t('templates')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tp in templates)
                  InputChip(
                    label: Text(tp['name'] as String),
                    onPressed: () => _apply(Map<String, dynamic>.from(tp['config'] as Map)),
                    onDeleted: () async {
                      await state.study?.deleteTemplate(tp['id'] as String);
                      setState(() {});
                    },
                  ),
              ],
            ),
          ],
          SectionHeader(t('custom_subjects')),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final s in state.content.subjects)
                  ListTile(
                    dense: true,
                    leading: SubjectBadge(icon: s.icon, color: s.color, size: 30),
                    title: Text(s.title(state.lang)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: (_counts[s.id] ?? 0) == 0
                              ? null
                              : () => setState(() => _counts[s.id] = (_counts[s.id] ?? 0) - 5),
                        ),
                        SizedBox(width: 28, child: Text('${_counts[s.id] ?? 0}', textAlign: TextAlign.center)),
                        IconButton(
                          key: ValueKey('add_${s.id}'),
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: (_counts[s.id] ?? 0) >= 40
                              ? null
                              : () => setState(() => _counts[s.id] = (_counts[s.id] ?? 0) + 5),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SectionHeader(t('difficulty')),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(t('any')),
                selected: _difficulty == null,
                onSelected: (_) => setState(() => _difficulty = null),
              ),
              for (final d in Difficulty.values)
                ChoiceChip(
                  label: Text(t.difficulty(d)),
                  selected: _difficulty == d,
                  onSelected: (_) => setState(() => _difficulty = d),
                ),
            ],
          ),
          SectionHeader(t('question_type')),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(t('any')),
                selected: _kind == null,
                onSelected: (_) => setState(() => _kind = null),
              ),
              ChoiceChip(
                label: Text(t('kind_single')),
                selected: _kind == QuestionKind.single,
                onSelected: (_) => setState(() => _kind = QuestionKind.single),
              ),
              ChoiceChip(
                label: Text(t('kind_multiple')),
                selected: _kind == QuestionKind.multiple,
                onSelected: (_) => setState(() => _kind = QuestionKind.multiple),
              ),
            ],
          ),
          SectionHeader(t('time_limit')),
          Wrap(
            spacing: 8,
            children: [
              for (final m in const [0, 10, 20, 30, 60])
                ChoiceChip(
                  label: Text(m == 0 ? t('no_limit') : t('n_minutes', {'n': m})),
                  selected: _minutes == m,
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: SwitchListTile(
              value: _feedback,
              onChanged: (v) => setState(() => _feedback = v),
              title: Text(t('instant_feedback')),
            ),
          ),
          const SizedBox(height: 18),
          GradientButton(
            label: '${t('start')} · $total',
            icon: Icons.play_arrow_rounded,
            loading: _busy,
            onPressed: total == 0 ? null : _start,
          ),
        ],
      ),
    );
  }
}
