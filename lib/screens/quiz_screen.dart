import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../logic/exam_engine.dart';
import '../logic/study_logic.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'result_screen.dart';
import 'study/notes_screen.dart';
import 'study/step_solution.dart';

class QuizSection {
  final Subject subject;
  final List<Question> questions;
  const QuizSection(this.subject, this.questions);
}

/// Runs practice tests (instant feedback + explanation) and full UNT simulations
/// (countdown, free navigation between questions, automatic submission at time-out).
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.sections,
    required this.mode,
    required this.lang,
    this.timeLimitSeconds,
    this.instantFeedback = false,
    this.combinationId,
    this.fiftyFiftyHints = 0,
    this.onFinished,
  });

  final List<QuizSection> sections;
  final TestMode mode;
  final String lang;
  final int? timeLimitSeconds;
  final bool instantFeedback;
  final String? combinationId;

  /// 50/50 mode: how many times the student may hide wrong options in this test (0 = off).
  final int fiftyFiftyHints;

  /// Called with the saved attempt (e.g. to store the daily-challenge result).
  final Future<void> Function(Attempt attempt)? onFinished;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<({Question q, Subject s})> _items;
  late final List<List<int>> _order;
  late final List<Set<int>> _selected;
  late final List<bool> _checked;
  late final List<int> _timeSpent;
  late final List<Set<int>> _hidden;
  late int _hintsLeft;
  final _startedAt = DateTime.now();
  final _engine = ExamEngine();
  Timer? _timer;
  int _index = 0;
  int _elapsed = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _items = [
      for (final s in widget.sections)
        for (final q in s.questions) (q: q, s: s.subject),
    ];
    _order = [for (final it in _items) _engine.shuffledOrder(it.q.options.length)];
    _selected = List.generate(_items.length, (_) => <int>{});
    _checked = List.filled(_items.length, false);
    _timeSpent = List.filled(_items.length, 0);
    _hidden = List.generate(_items.length, (_) => <int>{});
    _hintsLeft = widget.fiftyFiftyHints;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _state = AppScope.read(context);
    if (_items.isNotEmpty) _state.markSeen(_items.first.q);
  }

  late final AppState _state;

  @override
  void dispose() {
    _timer?.cancel();
    _state.flushHistory();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    setState(() {
      _elapsed++;
      _timeSpent[_index]++;
    });
    final limit = widget.timeLimitSeconds;
    if (limit != null && _elapsed >= limit) _finish(timeout: true);
  }

  Question get _q => _items[_index].q;
  bool get _locked => widget.instantFeedback && _checked[_index];

  void _useFiftyFifty() {
    if (_hintsLeft <= 0 || _hidden[_index].isNotEmpty || _locked) return;
    final hide = StudyLogic.fiftyFifty(_q, Random());
    if (hide.isEmpty) return;
    setState(() {
      _hidden[_index] = hide;
      _selected[_index].removeAll(hide);
      _hintsLeft--;
    });
  }

  void _toggle(int optionIndex) {
    if (_locked || _hidden[_index].contains(optionIndex)) return;
    setState(() {
      final sel = _selected[_index];
      if (_q.kind == QuestionKind.single) {
        sel
          ..clear()
          ..add(optionIndex);
        if (widget.instantFeedback) _checked[_index] = true;
      } else {
        sel.contains(optionIndex) ? sel.remove(optionIndex) : sel.add(optionIndex);
      }
    });
  }

  void _go(int i) {
    setState(() => _index = i.clamp(0, _items.length - 1));
    _state.markSeen(_items[_index].q);
  }

  Future<void> _finish({bool timeout = false}) async {
    if (_finishing) return;
    final t = context.tr;
    if (!timeout && widget.mode == TestMode.simulation) {
      final unanswered = _selected.where((s) => s.isEmpty).length;
      final ok = await confirm(
        context,
        unanswered > 0 ? t('finish_unanswered', {'n': unanswered}) : t('finish_confirm'),
        confirmLabel: t('finish'),
      );
      if (!ok || !mounted) return;
    }
    _finishing = true;
    _timer?.cancel();
    final answers = <AnswerRecord>[];
    for (var i = 0; i < _items.length; i++) {
      final q = _items[i].q;
      final sel = _selected[i].toList()..sort();
      answers.add(AnswerRecord(
        questionId: q.id,
        subjectId: q.subjectId,
        selected: sel,
        isCorrect: ExamEngine.isCorrect(q, sel),
        points: ExamEngine.scoreAnswer(q, sel),
        maxPoints: q.points,
        timeSeconds: _timeSpent[i],
      ));
    }
    final attempt = Attempt(
      id: newUuid(),
      mode: widget.mode,
      lang: widget.lang,
      subjectIds: widget.sections.map((s) => s.subject.id).toList(),
      combinationId: widget.combinationId,
      startedAt: _startedAt,
      finishedAt: DateTime.now(),
      durationSeconds: _elapsed,
      answers: answers,
    );
    final state = AppScope.read(context);
    await state.recordAttempt(attempt);
    await widget.onFinished?.call(attempt);
    if (!mounted) return;
    if (timeout) showSnack(context, t('time_up'));
    await Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ResultScreen(
        attempt: attempt,
        questions: {for (final it in _items) it.q.id: it.q},
      ),
    ));
  }

  Future<bool> _confirmExit() async {
    if (_selected.every((s) => s.isEmpty)) return true;
    return confirm(context, context.tr('exit_test_confirm'), confirmLabel: context.tr('exit'), danger: true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final item = _items[_index];
    final q = item.q;
    final limit = widget.timeLimitSeconds;
    final remaining = limit == null ? null : (limit - _elapsed).clamp(0, limit);
    final answered = _selected.where((s) => s.isNotEmpty).length;
    final bookmarked = state.progress?.isBookmarked(q.id) ?? false;
    final showResult = widget.instantFeedback && _checked[_index];
    final isRight = showResult && ExamEngine.isCorrect(q, _selected[_index].toList());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmExit()) nav.pop();
      },
      child: AppPage(
        title: widget.mode == TestMode.simulation ? t('unt_simulator') : item.s.title(state.lang),
        actions: [
          if (remaining != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Row(children: [
                  Icon(Icons.timer_outlined, size: 18, color: remaining < 300 ? AppColors.danger : AppColors.textDim),
                  const SizedBox(width: 4),
                  Text(clock(remaining),
                      style: TextStyle(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: remaining < 300 ? AppColors.danger : AppColors.text,
                        fontWeight: FontWeight.w700,
                      )),
                ]),
              ),
            )
          else
            Center(child: Text(clock(_elapsed), style: const TextStyle(color: AppColors.textDim))),
          if (widget.fiftyFiftyHints > 0)
            TextButton.icon(
              key: const ValueKey('fifty_fifty'),
              onPressed: _hintsLeft > 0 && _hidden[_index].isEmpty && !_locked ? _useFiftyFifty : null,
              icon: const Icon(Icons.exposure_neg_2, size: 18),
              label: Text('50/50 · $_hintsLeft'),
            ),
          IconButton(
            tooltip: t('note'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => NoteEditorScreen(subjectId: q.subjectId, questionId: q.id, initialTitle: q.text),
            )),
            icon: Icon(state.study?.noteForQuestion(q.id) != null ? Icons.sticky_note_2 : Icons.sticky_note_2_outlined),
          ),
          IconButton(
            tooltip: t('bookmark'),
            onPressed: () async {
              await state.progress?.toggleBookmark(q.id);
              setState(() {});
            },
            icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_outline, color: bookmarked ? AppColors.warning : null),
          ),
          if (widget.mode == TestMode.simulation)
            IconButton(tooltip: t('questions_map'), onPressed: () => _showMap(context), icon: const Icon(Icons.grid_view_rounded)),
        ],
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('${_index + 1} / ${_items.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                if (widget.sections.length > 1)
                  Flexible(
                    child: Text(item.s.title(state.lang),
                        overflow: TextOverflow.ellipsis, style: TextStyle(color: Color(item.s.color), fontWeight: FontWeight.w600)),
                  ),
              ]),
              const SizedBox(height: 8),
              GlowProgress(value: widget.instantFeedback ? (_index + 1) / _items.length : answered / _items.length, height: 6),
            ]),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: ListView(
                key: ValueKey(_index),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Wrap(spacing: 6, children: [
                    _Tag(t.difficulty(q.difficulty)),
                    if (q.kind == QuestionKind.multiple) _Tag(t('kind_multiple_hint'), color: AppColors.cyan),
                  ]),
                  const SizedBox(height: 12),
                  Text(q.text, style: const TextStyle(fontSize: 18, height: 1.4, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 18),
                  for (var k = 0; k < _order[_index].length; k++)
                    if (!_hidden[_index].contains(_order[_index][k]))
                    _OptionTile(
                      letter: String.fromCharCode(65 + k),
                      text: q.options[_order[_index][k]],
                      selected: _selected[_index].contains(_order[_index][k]),
                      multiple: q.kind == QuestionKind.multiple,
                      reveal: showResult,
                      correct: q.correct.contains(_order[_index][k]),
                      onTap: () => _toggle(_order[_index][k]),
                    ),
                  if (showResult) ...[
                    const SizedBox(height: 8),
                    _FeedbackCard(correct: isRight, explanation: q.explanation),
                    const SizedBox(height: 8),
                    StepSolutionButton(question: q),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _buildControls(t, q),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildControls(Tr t, Question q) {
    final last = _index == _items.length - 1;
    if (widget.instantFeedback) {
      if (!_checked[_index]) {
        return GradientButton(
          label: t('check_answer'),
          icon: Icons.check,
          onPressed: _selected[_index].isEmpty ? null : () => setState(() => _checked[_index] = true),
        );
      }
      return GradientButton(
        label: last ? t('finish') : t('next_question'),
        icon: last ? Icons.flag : Icons.arrow_forward,
        onPressed: last ? () => _finish() : () => _go(_index + 1),
      );
    }
    return Row(children: [
      IconButton.filledTonal(onPressed: _index == 0 ? null : () => _go(_index - 1), icon: const Icon(Icons.arrow_back)),
      const SizedBox(width: 10),
      Expanded(
        child: GradientButton(
          label: last ? t('finish') : t('next_question'),
          icon: last ? Icons.flag : Icons.arrow_forward,
          onPressed: last ? () => _finish() : () => _go(_index + 1),
        ),
      ),
      const SizedBox(width: 10),
      IconButton.filledTonal(onPressed: () => _finish(), icon: const Icon(Icons.flag_outlined), tooltip: t('finish')),
    ]);
  }

  void _showMap(BuildContext context) {
    final state = AppScope.read(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.navy2,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (ctx, controller) => ListView(controller: controller, padding: const EdgeInsets.all(16), children: [
          for (final section in widget.sections) ...[
            Text(section.subject.title(state.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < _items.length; i++)
                if (_items[i].s.id == section.subject.id)
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _go(i);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: _selected[i].isNotEmpty ? AppColors.primaryGradient : null,
                        color: _selected[i].isEmpty ? AppColors.glass : null,
                        border: Border.all(color: i == _index ? AppColors.cyan : AppColors.glassBorder, width: i == _index ? 2 : 1),
                      ),
                      child: Text('${i + 1}'),
                    ),
                  ),
            ]),
            const SizedBox(height: 16),
          ],
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.color = AppColors.violet});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.selected,
    required this.multiple,
    required this.reveal,
    required this.correct,
    required this.onTap,
  });
  final String letter;
  final String text;
  final bool selected;
  final bool multiple;
  final bool reveal;
  final bool correct;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color border = AppColors.glassBorder;
    Color fill = Colors.white.withValues(alpha: 0.05);
    Widget? trailing;
    if (reveal && correct) {
      border = AppColors.success;
      fill = AppColors.success.withValues(alpha: 0.15);
      trailing = const Icon(Icons.check_circle, color: AppColors.success);
    } else if (reveal && selected && !correct) {
      border = AppColors.danger;
      fill = AppColors.danger.withValues(alpha: 0.15);
      trailing = const Icon(Icons.cancel, color: AppColors.danger);
    } else if (selected) {
      border = AppColors.violet;
      fill = AppColors.purple.withValues(alpha: 0.22);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: selected || (reveal && correct) ? 1.8 : 1),
          boxShadow: selected ? [BoxShadow(color: border.withValues(alpha: 0.3), blurRadius: 12)] : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: multiple ? BoxShape.rectangle : BoxShape.circle,
                    borderRadius: multiple ? BorderRadius.circular(8) : null,
                    color: (selected || (reveal && correct)) ? border : Colors.white.withValues(alpha: 0.1),
                  ),
                  child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(text, style: const TextStyle(fontSize: 16))),
                ?trailing,
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.correct, required this.explanation});
  final bool correct;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final color = correct ? AppColors.success : AppColors.danger;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: GlassCard(
        borderColor: color,
        gradient: LinearGradient(colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0.08)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(correct ? Icons.check_circle : Icons.error, color: color, size: 28),
            const SizedBox(width: 10),
            Text(correct ? t('correct_answer') : t('wrong_answer'),
                style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 8),
          Text(explanation, style: const TextStyle(height: 1.4)),
        ]),
      ),
    );
  }
}
