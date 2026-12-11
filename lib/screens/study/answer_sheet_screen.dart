import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/exam_engine.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../result_screen.dart';
import 'notes_screen.dart';

/// UNT answer sheet practice: the questions are read from a booklet-style list and answers are
/// marked by filling bubbles on a separate answer sheet, as on the real exam.
class AnswerSheetSetupScreen extends StatefulWidget {
  const AnswerSheetSetupScreen({super.key});

  @override
  State<AnswerSheetSetupScreen> createState() => _AnswerSheetSetupScreenState();
}

class _AnswerSheetSetupScreenState extends State<AnswerSheetSetupScreen> {
  String? _subjectId;
  int _count = 20;

  Future<void> _start() async {
    final state = AppScope.read(context);
    final s = state.content.subject(_subjectId ?? '');
    if (s == null) return;
    final pool = await state.content.questions(s.id, state.lang);
    final picked = ExamEngine().pick(pool, count: _count, lastSeen: state.history?.lastSeen);
    if (!mounted) return;
    if (picked.isEmpty) {
      showSnack(context, context.tr('rotation_all_seen'), error: true);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnswerSheetScreen(subject: s, questions: picked),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return AppPage(
      title: t('answer_sheet'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(t('answer_sheet_hint'), style: const TextStyle(color: AppColors.textDim)),
          SectionHeader(t('choose_subject')),
          SubjectFilter(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v), allLabel: '—'),
          SectionHeader(t('question_count')),
          Wrap(
            spacing: 8,
            children: [
              for (final n in const [10, 20, 30, 40])
                ChoiceChip(label: Text('$n'), selected: _count == n, onSelected: (_) => setState(() => _count = n)),
            ],
          ),
          const SizedBox(height: 20),
          GradientButton(label: t('start'), icon: Icons.grid_on, onPressed: _subjectId == null ? null : _start),
        ],
      ),
    );
  }
}

class AnswerSheetScreen extends StatefulWidget {
  const AnswerSheetScreen({super.key, required this.subject, required this.questions});
  final Subject subject;
  final List<Question> questions;

  @override
  State<AnswerSheetScreen> createState() => _AnswerSheetScreenState();
}

class _AnswerSheetScreenState extends State<AnswerSheetScreen> {
  late final List<Set<int>> _marks = List.generate(widget.questions.length, (_) => <int>{});
  final _startedAt = DateTime.now();
  final _sw = Stopwatch()..start();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    for (final q in widget.questions) {
      state.markSeen(q);
    }
  }

  void _mark(int qi, int option) {
    final q = widget.questions[qi];
    setState(() {
      final m = _marks[qi];
      if (q.kind == QuestionKind.single) {
        final had = m.contains(option);
        m.clear();
        if (!had) m.add(option);
      } else {
        m.contains(option) ? m.remove(option) : m.add(option);
      }
    });
  }

  Future<void> _submit() async {
    final t = context.tr;
    final empty = _marks.where((m) => m.isEmpty).length;
    final ok = await confirm(
      context,
      empty > 0 ? t('finish_unanswered', {'n': empty}) : t('finish_confirm'),
      confirmLabel: t('finish'),
    );
    if (!ok) return;
    if (!mounted || _done) return;
    _done = true;
    final state = AppScope.read(context);
    final answers = [
      for (var i = 0; i < widget.questions.length; i++)
        () {
          final q = widget.questions[i];
          final sel = _marks[i].toList()..sort();
          return AnswerRecord(
            questionId: q.id,
            subjectId: q.subjectId,
            selected: sel,
            isCorrect: ExamEngine.isCorrect(q, sel),
            points: ExamEngine.scoreAnswer(q, sel),
            maxPoints: q.points,
            timeSeconds: _sw.elapsed.inSeconds ~/ widget.questions.length,
          );
        }(),
    ];
    final attempt = Attempt(
      id: newUuid(),
      mode: TestMode.sheet,
      lang: state.lang,
      subjectIds: [widget.subject.id],
      startedAt: _startedAt,
      finishedAt: DateTime.now(),
      durationSeconds: _sw.elapsed.inSeconds,
      answers: answers,
    );
    await state.recordAttempt(attempt);
    await state.flushHistory();
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultScreen(attempt: attempt, questions: {for (final q in widget.questions) q.id: q}),
        ),
      ),
    );
  }

  Widget _bubble(int qi, int option, {double size = 26}) {
    final on = _marks[qi].contains(option);
    return GestureDetector(
      key: ValueKey('bubble_${qi}_$option'),
      onTap: () => _mark(qi, option),
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? AppColors.text : Colors.transparent,
          border: Border.all(color: on ? AppColors.text : AppColors.textDim, width: 1.4),
        ),
        child: Text(
          String.fromCharCode(65 + option),
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: on ? AppColors.navy : AppColors.textDim,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final qs = widget.questions;
    final filled = _marks.where((m) => m.isNotEmpty).length;
    return DefaultTabController(
      length: 2,
      child: AppPage(
        title: t('answer_sheet'),
        bottom: TabBar(
          indicatorColor: AppColors.cyan,
          tabs: [
            Tab(text: t('booklet')),
            Tab(text: '${t('answer_sheet')} · $filled/${qs.length}'),
          ],
        ),
        actions: [IconButton(tooltip: t('finish'), onPressed: _submit, icon: const Icon(Icons.flag_outlined))],
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (var i = 0; i < qs.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${qs[i].text}',
                          style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35),
                        ),
                        if (qs[i].kind == QuestionKind.multiple)
                          Text(t('kind_multiple_hint'), style: const TextStyle(color: AppColors.cyan, fontSize: 12)),
                        const SizedBox(height: 4),
                        for (var k = 0; k < qs[i].options.length; k++)
                          Padding(
                            padding: const EdgeInsets.only(left: 10, top: 2),
                            child: Text('${String.fromCharCode(65 + k)}) ${qs[i].options[k]}'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GlassCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < qs.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              ),
                              for (var k = 0; k < qs[i].options.length; k++) _bubble(i, k),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GradientButton(label: t('finish'), icon: Icons.flag, onPressed: _submit),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
