import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/exam_engine.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'notes_screen.dart';

/// Speed answer mode: answer as many single-answer questions as possible in 60 seconds.
/// A wrong answer costs 3 seconds. The record per subject is kept.
class SpeedModeScreen extends StatefulWidget {
  const SpeedModeScreen({super.key});

  @override
  State<SpeedModeScreen> createState() => _SpeedModeScreenState();
}

class _SpeedModeScreenState extends State<SpeedModeScreen> {
  static const duration = 60;
  String? _subjectId;
  List<Question> _pool = [];
  int _i = 0;
  int _left = duration;
  Timer? _timer;
  bool _running = false;
  bool _over = false;
  bool _record = false;
  final _answers = <AnswerRecord>[];
  DateTime _startedAt = DateTime.now();
  DateTime _shownAt = DateTime.now();
  List<int> _order = [];
  int? _flash; // option just tapped
  final _engine = ExamEngine();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    final state = AppScope.read(context);
    final s = state.content.subject(_subjectId ?? '');
    if (s == null) return;
    final pool = await state.content.questions(s.id, state.lang);
    final singles = _engine.pick(pool, count: 200, kind: QuestionKind.single);
    if (!mounted) return;
    if (singles.isEmpty) {
      showSnack(context, context.tr('no_questions_filter'), error: true);
      return;
    }
    setState(() {
      _pool = singles;
      _i = 0;
      _left = duration;
      _answers.clear();
      _running = true;
      _over = false;
      _record = false;
      _startedAt = DateTime.now();
      _next(first: true);
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _finish();
    });
  }

  void _next({bool first = false}) {
    if (!first) _i = (_i + 1) % _pool.length;
    _order = _engine.shuffledOrder(_pool[_i].options.length);
    _shownAt = DateTime.now();
    _flash = null;
  }

  void _answer(int option) {
    if (!_running || _flash != null) return;
    final q = _pool[_i];
    final ok = q.correct.contains(option);
    _answers.add(
      AnswerRecord(
        questionId: q.id,
        subjectId: q.subjectId,
        selected: [option],
        isCorrect: ok,
        points: ok ? q.points : 0,
        maxPoints: q.points,
        timeSeconds: DateTime.now().difference(_shownAt).inSeconds,
      ),
    );
    setState(() {
      _flash = option;
      if (!ok) _left = (_left - 3).clamp(0, duration);
    });
    AppScope.read(context).markSeen(q);
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted || !_running) return;
      if (_left <= 0) {
        _finish();
      } else {
        setState(_next);
      }
    });
  }

  Future<void> _finish() async {
    if (!_running) return;
    _timer?.cancel();
    final state = AppScope.read(context);
    setState(() {
      _running = false;
      _over = true;
    });
    if (_answers.isEmpty) return;
    final correct = _answers.where((a) => a.isCorrect).length;
    await state.recordAttempt(
      Attempt(
        id: newUuid(),
        mode: TestMode.speed,
        lang: state.lang,
        subjectIds: [_subjectId!],
        startedAt: _startedAt,
        finishedAt: DateTime.now(),
        durationSeconds: DateTime.now().difference(_startedAt).inSeconds,
        answers: List.of(_answers),
      ),
    );
    await state.flushHistory();
    final record = await state.study?.saveSpeed(_subjectId!, correct) ?? false;
    if (mounted) setState(() => _record = record);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final correct = _answers.where((a) => a.isCorrect).length;
    if (_running) {
      final q = _pool[_i];
      return AppPage(
        title: t('speed_mode'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '⏱ $_left',
                style: TextStyle(fontWeight: FontWeight.w900, color: _left <= 10 ? AppColors.danger : AppColors.text),
              ),
            ),
          ),
        ],
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            GlowProgress(value: _left / duration, color: _left <= 10 ? AppColors.danger : AppColors.warning),
            const SizedBox(height: 10),
            Text('✓ $correct   ✗ ${_answers.length - correct}', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(q.text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.4)),
            const SizedBox(height: 14),
            for (final o in _order)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  onTap: () => _answer(o),
                  borderColor: _flash == null
                      ? null
                      : q.correct.contains(o)
                      ? AppColors.success
                      : (_flash == o ? AppColors.danger : null),
                  padding: const EdgeInsets.all(14),
                  child: Text(q.options[o], style: const TextStyle(fontSize: 16)),
                ),
              ),
          ],
        ),
      );
    }
    return AppPage(
      title: t('speed_mode'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_over)
            GlassCard(
              borderColor: _record ? AppColors.gold : AppColors.cyan,
              child: Column(
                children: [
                  Text(t('speed_result'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('$correct', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900)),
                  Text(t('speed_answered', {'n': _answers.length}), style: const TextStyle(color: AppColors.textDim)),
                  if (_record)
                    Text(
                      t('new_record'),
                      style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800),
                    ),
                ],
              ),
            ),
          if (!_over) Text(t('speed_hint'), style: const TextStyle(color: AppColors.textDim)),
          SectionHeader(t('choose_subject')),
          SubjectFilter(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v), allLabel: '—'),
          if (_subjectId != null) ...[
            const SizedBox(height: 10),
            Text(
              t('speed_best', {'n': state.study?.speedBest(_subjectId!) ?? 0}),
              style: const TextStyle(color: AppColors.gold),
            ),
          ],
          const SizedBox(height: 18),
          GradientButton(
            label: _over ? t('play_again') : t('start'),
            icon: Icons.bolt,
            onPressed: _subjectId == null ? null : _start,
          ),
        ],
      ),
    );
  }
}
