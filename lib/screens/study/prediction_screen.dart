import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Predicted UNT score for the compulsory subjects plus a chosen profile pair, from the student's
/// own results on this device, with an uncertainty range.
class PredictionScreen extends StatefulWidget {
  const PredictionScreen({super.key});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  Combination? _combo;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final content = state.content;
    _combo ??= content.combinations.isEmpty ? null : content.combinations.first;
    final combo = _combo;
    final subjects = <Subject>[
      ...content.compulsory,
      if (combo != null) ...[content.subject(combo.subjectA), content.subject(combo.subjectB)].whereType<Subject>(),
    ];
    final p = StudyLogic.predictScore(state.progress?.attempts ?? const <Attempt>[], subjects);
    final target = state.profile?.targetScore;
    return AppPage(
      title: t('predicted_score'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          DropdownButton<Combination>(
            value: combo,
            isExpanded: true,
            dropdownColor: AppColors.navy2,
            items: [
              for (final c in content.combinations)
                DropdownMenuItem(
                  value: c,
                  child: Text(
                    '${content.subject(c.subjectA)?.title(state.lang)} + ${content.subject(c.subjectB)?.title(state.lang)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _combo = v),
          ),
          const SizedBox(height: 12),
          GlassCard(
            gradient: LinearGradient(
              colors: [AppColors.purple.withValues(alpha: 0.35), AppColors.blue.withValues(alpha: 0.18)],
            ),
            child: Column(
              children: [
                Text(t('predicted_score'), style: const TextStyle(color: AppColors.textDim)),
                Text(
                  '${p.score}',
                  key: const ValueKey('predicted_value'),
                  style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900),
                ),
                Text('/ ${p.max}', style: const TextStyle(color: AppColors.textDim)),
                const SizedBox(height: 6),
                Text(t('predicted_range', {'lo': p.low, 'hi': p.high}), style: const TextStyle(color: AppColors.cyan)),
                if (target != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    t('target_score_is', {'n': target}),
                    style: TextStyle(
                      color: p.score >= target ? AppColors.success : AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (p.answered < 50) ...[
            const SizedBox(height: 10),
            Text(t('predicted_low_data'), style: const TextStyle(color: AppColors.warning)),
          ],
          SectionHeader(t('by_subject')),
          GlassCard(
            child: BarListView(
              items: [
                for (final s in p.subjects)
                  BarItem(
                    '${content.subject(s.subjectId)?.title(state.lang) ?? s.subjectId}${s.answered == 0 ? ' *' : ''}',
                    s.max == 0 ? 0 : s.score / s.max,
                    '${s.score}/${s.max}',
                    Color(content.subject(s.subjectId)?.color ?? 0xFF7B3FF2),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(t('predicted_note'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
        ],
      ),
    );
  }
}
