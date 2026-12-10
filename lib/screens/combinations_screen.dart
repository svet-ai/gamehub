import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Profile subject combinations with the university programmes and careers they lead to.
class CombinationsScreen extends StatelessWidget {
  const CombinationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final c = state.content;
    return AppPage(
      title: t('combinations'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t('combinations_hint'), style: const TextStyle(color: AppColors.textDim)),
        ),
        for (final combo in c.combinations)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  leading: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final id in [combo.subjectA, combo.subjectB])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: SubjectBadge(icon: c.subject(id)?.icon ?? 'school', color: c.subject(id)?.color ?? 0xFF7B3FF2, size: 32),
                      ),
                  ]),
                  title: Text(
                    '${c.subject(combo.subjectA)?.title(state.lang)} + ${c.subject(combo.subjectB)?.title(state.lang)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(t('n_directions', {'n': combo.careers.length}), style: const TextStyle(color: AppColors.textDim)),
                  children: [
                    if (combo.note != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          const Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(pickLang(combo.note, state.lang), style: const TextStyle(color: AppColors.warning))),
                        ]),
                      ),
                    for (final career in combo.careers) _CareerCard(career: career, lang: state.lang),
                  ],
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _CareerCard extends StatelessWidget {
  const _CareerCard({required this.career, required this.lang});
  final Career career;
  final String lang;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.school_outlined, color: AppColors.cyan, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(pickLang(career.name, lang), style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 6),
          Text(pickLang(career.description, lang), style: const TextStyle(color: AppColors.textDim, height: 1.35)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final p in pickLangList(career.professions, lang))
              Chip(
                label: Text(p, style: const TextStyle(fontSize: 12)),
                avatar: const Icon(Icons.work_outline, size: 14),
                visualDensity: VisualDensity.compact,
              ),
          ]),
        ]),
      );
}
