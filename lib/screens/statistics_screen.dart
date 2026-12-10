import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../logic/exam_engine.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'practice_setup_screen.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final p = state.progress;
    if (p == null) return const LoadingView();
    final attempts = p.attempts;
    final sims = p.simulations.reversed.toList();
    final history = attempts.reversed.toList();
    final per = p.perSubject.entries.toList()..sort((a, b) => b.value.answered.compareTo(a.value.answered));
    final weak = ExamEngine.weakestSubjects(attempts);
    final accuracy = p.questionsAnswered == 0 ? 0.0 : p.correctAnswers / p.questionsAnswered;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => state.syncAll(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
          Text(t('statistics'), style: Theme.of(context).textTheme.headlineMedium),
          if (p.pendingSync > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                const Icon(Icons.cloud_upload_outlined, size: 16, color: AppColors.warning),
                const SizedBox(width: 6),
                Text(t('pending_sync', {'n': p.pendingSync}), style: const TextStyle(color: AppColors.warning, fontSize: 12)),
              ]),
            ),
          const SizedBox(height: 14),
          StatGrid(children: [
            StatTile(label: t('tests_completed'), value: '${p.testsCompleted}', icon: Icons.assignment_turned_in_outlined),
            StatTile(label: t('questions_answered'), value: '${p.questionsAnswered}', icon: Icons.quiz_outlined, color: AppColors.blue),
            StatTile(label: t('correct'), value: '${p.correctAnswers}', icon: Icons.check_circle_outline, color: AppColors.success),
            StatTile(label: t('incorrect'), value: '${p.questionsAnswered - p.correctAnswers}', icon: Icons.cancel_outlined, color: AppColors.danger),
            StatTile(label: t('accuracy'), value: '${(accuracy * 100).round()}%', icon: Icons.percent, color: AppColors.cyan),
            StatTile(
                label: t('avg_unt_score'),
                value: p.averageSimulation == null ? '—' : p.averageSimulation!.toStringAsFixed(1),
                icon: Icons.school_outlined,
                color: AppColors.gold),
            StatTile(label: t('best_score'), value: '${p.bestSimulation ?? '—'}', icon: Icons.emoji_events_outlined, color: AppColors.gold),
            StatTile(label: t('study_time'), value: formatDuration(p.studySeconds), icon: Icons.timer_outlined, color: AppColors.violet),
          ]),
          SectionHeader(t('progress_over_time')),
          GlassCard(
            child: history.isEmpty
                ? Padding(padding: const EdgeInsets.all(20), child: Text(t('no_data_yet'), style: const TextStyle(color: AppColors.textDim)))
                : LineChartView(
                    maxY: 100,
                    valueSuffix: '%',
                    points: [
                      for (final a in history.length > 30 ? history.sublist(history.length - 30) : history)
                        ChartPoint(t.date(a.finishedAt), a.percent * 100),
                    ],
                  ),
          ),
          if (sims.isNotEmpty) ...[
            SectionHeader(t('simulation_scores')),
            GlassCard(
              child: LineChartView(
                maxY: state.content.examMaxScore.toDouble(),
                points: [
                  for (final a in sims)
                    ChartPoint(t.date(a.finishedAt), a.percent * state.content.examMaxScore),
                ],
              ),
            ),
          ],
          SectionHeader(t('by_subject')),
          GlassCard(
            child: per.isEmpty
                ? Padding(padding: const EdgeInsets.all(20), child: Text(t('no_data_yet'), style: const TextStyle(color: AppColors.textDim)))
                : BarListView(items: [
                    for (final e in per)
                      BarItem(
                        '${state.content.subject(e.key)?.title(state.lang) ?? e.key} · ${e.value.answered}',
                        e.value.answered == 0 ? 0 : e.value.correct / e.value.answered,
                        '${(e.value.answered == 0 ? 0 : e.value.correct * 100 / e.value.answered).round()}%',
                        Color(state.content.subject(e.key)?.color ?? 0xFF7B3FF2),
                      ),
                  ]),
          ),
          if (weak.isNotEmpty) ...[
            SectionHeader(t('recommendations')),
            for (final w in weak.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeSetupScreen(initialSubject: w.key))),
                  child: Row(children: [
                    const Icon(Icons.trending_up, color: AppColors.cyan),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t('recommend_line', {
                        's': state.content.subject(w.key)?.title(state.lang) ?? w.key,
                        'p': (w.value * 100).round(),
                      })),
                    ),
                    const Icon(Icons.chevron_right),
                  ]),
                ),
              ),
          ],
          SectionHeader(t('exam_history')),
          if (attempts.isEmpty)
            Text(t('no_data_yet'), style: const TextStyle(color: AppColors.textDim))
          else
            for (final a in attempts.take(30)) _HistoryTile(attempt: a),
        ]),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.attempt});
  final Attempt attempt;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final names = attempt.subjectIds.map((id) => state.content.subject(id)?.title(state.lang) ?? id).join(', ');
    final icon = switch (attempt.mode) {
      TestMode.simulation => Icons.timer_outlined,
      TestMode.mistakes => Icons.replay,
      TestMode.practice => Icons.fact_check_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Icon(icon, color: AppColors.violet),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('mode_${attempt.mode.name}'), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(names, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              Text('${t.dateTime(attempt.finishedAt)} · ${formatDuration(attempt.durationSeconds)}',
                  style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${attempt.score}/${attempt.maxScore}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Icon(attempt.synced ? Icons.cloud_done_outlined : Icons.cloud_queue,
                size: 14, color: attempt.synced ? AppColors.success : AppColors.warning),
          ]),
        ]),
      ),
    );
  }
}
