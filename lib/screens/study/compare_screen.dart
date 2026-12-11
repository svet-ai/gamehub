import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Subject comparison: two subjects side by side (accuracy, answers, average time per question,
/// predicted UNT points) and their accuracy trend.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  String? _a;
  String? _b;

  Widget _picker(AppState state, String? value, ValueChanged<String?> onChanged) => DropdownButton<String>(
    value: value,
    isExpanded: true,
    dropdownColor: AppColors.navy2,
    hint: Text(context.tr('choose_subject')),
    items: [for (final s in state.content.subjects) DropdownMenuItem(value: s.id, child: Text(s.title(state.lang)))],
    onChanged: onChanged,
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final attempts = state.progress?.attempts ?? const <Attempt>[];
    final a = _a == null ? null : StudyLogic.subjectStats(attempts, _a!);
    final b = _b == null ? null : StudyLogic.subjectStats(attempts, _b!);
    Subject? sa = _a == null ? null : state.content.subject(_a!);
    Subject? sb = _b == null ? null : state.content.subject(_b!);
    Widget row(String label, String va, String vb, {bool? aWins}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              va,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, color: aWins == true ? AppColors.success : null),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textDim, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              vb,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, color: aWins == false ? AppColors.success : null),
            ),
          ),
        ],
      ),
    );
    return AppPage(
      title: t('subject_compare'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: _picker(state, _a, (v) => setState(() => _a = v))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              Expanded(child: _picker(state, _b, (v) => setState(() => _b = v))),
            ],
          ),
          const SizedBox(height: 14),
          if (a != null && b != null && sa != null && sb != null) ...[
            GlassCard(
              child: Column(
                children: [
                  row(
                    t('accuracy'),
                    '${(a.accuracy * 100).round()}%',
                    '${(b.accuracy * 100).round()}%',
                    aWins: a.accuracy == b.accuracy ? null : a.accuracy > b.accuracy,
                  ),
                  row(
                    t('questions_answered'),
                    '${a.answered}',
                    '${b.answered}',
                    aWins: a.answered == b.answered ? null : a.answered > b.answered,
                  ),
                  row(
                    t('avg_time_question'),
                    '${a.avgSeconds.toStringAsFixed(1)} s',
                    '${b.avgSeconds.toStringAsFixed(1)} s',
                    aWins: a.answered == 0 || b.answered == 0 || a.avgSeconds == b.avgSeconds
                        ? null
                        : a.avgSeconds < b.avgSeconds,
                  ),
                  row(
                    t('predicted_points'),
                    '${(a.accuracy * sa.untMaxPoints).round()}/${sa.untMaxPoints}',
                    '${(b.accuracy * sb.untMaxPoints).round()}/${sb.untMaxPoints}',
                  ),
                ],
              ),
            ),
            if (a.answered == 0 || b.answered == 0) ...[
              const SizedBox(height: 10),
              Text(t('compare_need_data'), style: const TextStyle(color: AppColors.warning)),
            ],
            for (final (s, st) in [(sa, a), (sb, b)])
              if (st.trend.length > 1) ...[
                SectionHeader('${s.title(state.lang)} · ${t('progress_over_time')}'),
                GlassCard(
                  child: LineChartView(
                    maxY: 100,
                    valueSuffix: '%',
                    points: [for (final p in st.trend) ChartPoint(p.day.substring(5), p.accuracy * 100)],
                  ),
                ),
              ],
          ] else
            EmptyView(message: t('compare_pick'), icon: Icons.compare_arrows),
        ],
      ),
    );
  }
}
