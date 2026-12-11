import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Weekly and monthly reports with a comparison to the previous period. The text summary can be
/// copied (e.g. to send to a teacher).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _monthly = false;
  int _offset = 0; // 0 = current period, 1 = previous, ...

  (DateTime, DateTime) _range(int offset) {
    final now = DateTime.now();
    if (_monthly) {
      final from = DateTime(now.year, now.month - offset);
      return (from, DateTime(from.year, from.month + 1));
    }
    final from = StudyLogic.startOfWeek(now).subtract(Duration(days: 7 * offset));
    return (from, from.add(const Duration(days: 7)));
  }

  PeriodStats _stats(AppState state, int offset) {
    final (from, to) = _range(offset);
    return StudyLogic.periodStats(
      state.progress?.attempts ?? const <Attempt>[],
      from,
      to,
      extraStudySeconds: state.study?.sessionSecondsBetween(from, to) ?? 0,
    );
  }

  String _summary(Tr t, AppState state, PeriodStats s) {
    String name(String? id) => id == null ? '—' : state.content.subject(id)?.title(state.lang) ?? id;
    return [
      '${_monthly ? t('report_monthly') : t('report_weekly')}: ${t.date(s.from)} – ${t.date(s.to.subtract(const Duration(days: 1)))}',
      '${t('tests_completed')}: ${s.tests}',
      '${t('questions_answered')}: ${s.answered}',
      '${t('accuracy')}: ${(s.accuracy * 100).round()}%',
      '${t('study_time')}: ${formatDuration(s.studySeconds)}',
      '${t('active_days')}: ${s.activeDays}',
      '${t('best_score')}: ${s.bestSimulation ?? '—'}',
      '${t('strongest_subject')}: ${name(s.strongest?.key)}',
      '${t('weakest_subject')}: ${name(s.weakest?.key)}',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final cur = _stats(state, _offset);
    final prev = _stats(state, _offset + 1);
    String delta(num a, num b, {String suffix = ''}) {
      final d = a - b;
      if (d == 0) return '±0$suffix';
      return '${d > 0 ? '+' : ''}${d is double ? d.toStringAsFixed(0) : d}$suffix';
    }

    final days = <ChartPoint>[];
    for (var d = cur.from; d.isBefore(cur.to); d = d.add(const Duration(days: 1))) {
      final s = StudyLogic.periodStats(
        state.progress?.attempts ?? const <Attempt>[],
        d,
        d.add(const Duration(days: 1)),
      );
      days.add(ChartPoint('${d.day}', s.answered.toDouble()));
    }
    return AppPage(
      title: t('reports'),
      actions: [
        IconButton(
          tooltip: t('copy'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _summary(t, state, cur)));
            if (context.mounted) showSnack(context, t('copied'));
          },
          icon: const Icon(Icons.copy),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(t('report_weekly'))),
              ButtonSegment(value: true, label: Text(t('report_monthly'))),
            ],
            selected: {_monthly},
            onSelectionChanged: (v) => setState(() {
              _monthly = v.first;
              _offset = 0;
            }),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(onPressed: () => setState(() => _offset++), icon: const Icon(Icons.chevron_left)),
              Expanded(
                child: Text(
                  '${t.date(cur.from)} – ${t.date(cur.to.subtract(const Duration(days: 1)))}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: _offset == 0 ? null : () => setState(() => _offset--),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          StatGrid(
            children: [
              StatTile(
                label: '${t('tests_completed')} (${delta(cur.tests, prev.tests)})',
                value: '${cur.tests}',
                icon: Icons.assignment_turned_in_outlined,
              ),
              StatTile(
                label: '${t('questions_answered')} (${delta(cur.answered, prev.answered)})',
                value: '${cur.answered}',
                icon: Icons.quiz_outlined,
                color: AppColors.blue,
              ),
              StatTile(
                label: '${t('accuracy')} (${delta(cur.accuracy * 100, prev.accuracy * 100, suffix: '%')})',
                value: '${(cur.accuracy * 100).round()}%',
                icon: Icons.percent,
                color: AppColors.success,
              ),
              StatTile(
                label: t('study_time'),
                value: formatDuration(cur.studySeconds),
                icon: Icons.timer_outlined,
                color: AppColors.violet,
              ),
              StatTile(
                label: t('active_days'),
                value: '${cur.activeDays}',
                icon: Icons.event_available,
                color: AppColors.cyan,
              ),
              StatTile(
                label: t('best_score'),
                value: '${cur.bestSimulation ?? '—'}',
                icon: Icons.emoji_events_outlined,
                color: AppColors.gold,
              ),
            ],
          ),
          SectionHeader(t('answers_per_day')),
          GlassCard(child: ColumnChartView(points: days)),
          if (cur.perSubject.isNotEmpty) ...[
            SectionHeader(t('by_subject')),
            GlassCard(
              child: BarListView(
                items: [
                  for (final e in cur.perSubject.entries)
                    BarItem(
                      state.content.subject(e.key)?.title(state.lang) ?? e.key,
                      e.value.answered == 0 ? 0 : e.value.correct / e.value.answered,
                      '${e.value.correct}/${e.value.answered}',
                      Color(state.content.subject(e.key)?.color ?? 0xFF7B3FF2),
                    ),
                ],
              ),
            ),
          ],
          if (cur.weakest != null) ...[
            const SizedBox(height: 12),
            GlassCard(
              child: Text(
                t('report_focus', {
                  's': state.content.subject(cur.weakest!.key)?.title(state.lang) ?? cur.weakest!.key,
                }),
                style: const TextStyle(color: AppColors.warning),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
