import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.attempt, required this.questions});
  final Attempt attempt;
  final Map<String, Question> questions;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final pct = attempt.percent;
    final color = pct >= 0.7 ? AppColors.success : pct >= 0.45 ? AppColors.warning : AppColors.danger;
    final per = attempt.perSubject;
    final wrong = attempt.answers.where((a) => !a.isCorrect).toList();
    return AppPage(
      title: t('results'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        GlassCard(
          child: Column(children: [
            SizedBox(
              width: 170,
              height: 170,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: pct),
                duration: const Duration(milliseconds: 1200),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => CustomPaint(
                  painter: _RingPainter(v, color),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${attempt.score}', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900)),
                      Text('/ ${attempt.maxScore} ${t('points')}', style: const TextStyle(color: AppColors.textDim)),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              pct >= 0.7 ? t('result_great') : pct >= 0.45 ? t('result_good') : t('result_keep_going'),
              textAlign: TextAlign.center,
              style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            if (attempt.mode == TestMode.simulation)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(t('simulation_scaled', {'s': (pct * state.content.examMaxScore).round(), 'm': state.content.examMaxScore}),
                    textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        StatGrid(children: [
          StatTile(label: t('correct'), value: '${attempt.correctCount}', icon: Icons.check_circle_outline, color: AppColors.success),
          StatTile(label: t('incorrect'), value: '${attempt.totalQuestions - attempt.correctCount}', icon: Icons.cancel_outlined, color: AppColors.danger),
          StatTile(label: t('accuracy'), value: '${(pct * 100).round()}%', icon: Icons.percent, color: AppColors.cyan),
          StatTile(label: t('time'), value: formatDuration(attempt.durationSeconds), icon: Icons.timer_outlined, color: AppColors.violet),
        ]),
        if (per.length > 1) ...[
          SectionHeader(t('by_subject')),
          GlassCard(
            child: BarListView(items: [
              for (final e in per.entries)
                BarItem(
                  state.content.subject(e.key)?.title(state.lang) ?? e.key,
                  e.value.max == 0 ? 0 : e.value.score / e.value.max,
                  '${e.value.score}/${e.value.max}',
                  Color(state.content.subject(e.key)?.color ?? 0xFF7B3FF2),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 18),
        GradientButton(
          label: t('review_mistakes_n', {'n': wrong.length}),
          icon: Icons.rate_review_outlined,
          onPressed: wrong.isEmpty
              ? null
              : () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ReviewScreen(attempt: attempt, questions: questions, onlyWrong: true))),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ReviewScreen(attempt: attempt, questions: questions))),
          icon: const Icon(Icons.list_alt),
          label: Text(t('review_all')),
        ),
        const SizedBox(height: 10),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t('back_home'))),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 10;
    canvas.drawCircle(center, r, Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -pi / 2,
      2 * pi * value,
      false,
      Paint()
        ..shader = SweepGradient(colors: [AppColors.purple, AppColors.blue, color], transform: const GradientRotation(-pi / 2))
            .createShader(Rect.fromCircle(center: center, radius: r))
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// Review of an attempt with the correct answers and explanations.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, required this.attempt, required this.questions, this.onlyWrong = false});
  final Attempt attempt;
  final Map<String, Question> questions;
  final bool onlyWrong;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final items = attempt.answers.where((a) => !onlyWrong || !a.isCorrect).toList();
    return AppPage(
      title: onlyWrong ? t('review_mistakes') : t('review_all'),
      body: items.isEmpty
          ? EmptyView(message: t('no_mistakes'), icon: Icons.celebration_outlined)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final a = items[i];
                final q = questions[a.questionId];
                if (q == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: QuestionReviewCard(question: q, selected: a.selected, index: i + 1),
                );
              },
            ),
    );
  }
}

/// Question with the student's answer, the correct answer and the explanation.
class QuestionReviewCard extends StatelessWidget {
  const QuestionReviewCard({super.key, required this.question, this.selected, this.index, this.trailing});
  final Question question;
  final List<int>? selected;
  final int? index;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final q = question;
    final bookmarked = state.progress?.isBookmarked(q.id) ?? false;
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (index != null)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 2),
              child: Text('$index.', style: const TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w700)),
            ),
          Expanded(child: Text(q.text, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35))),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => state.progress?.toggleBookmark(q.id).then((_) => state.refresh()),
            icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_outline, color: bookmarked ? AppColors.warning : AppColors.textDim),
          ),
          ?trailing,
        ]),
        const SizedBox(height: 8),
        for (var k = 0; k < q.options.length; k++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Icon(
                q.correct.contains(k)
                    ? Icons.check_circle
                    : (selected?.contains(k) ?? false)
                        ? Icons.cancel
                        : Icons.circle_outlined,
                size: 18,
                color: q.correct.contains(k)
                    ? AppColors.success
                    : (selected?.contains(k) ?? false)
                        ? AppColors.danger
                        : AppColors.textDim,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(q.options[k])),
            ]),
          ),
        if (selected != null && selected!.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(t('not_answered'), style: const TextStyle(color: AppColors.warning, fontSize: 12)),
          ),
        const Divider(height: 20, color: AppColors.glassBorder),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.lightbulb_outline, color: AppColors.gold, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(q.explanation, style: const TextStyle(color: AppColors.textDim, height: 1.4))),
        ]),
      ]),
    );
  }
}
