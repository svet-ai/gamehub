import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../logic/exam_engine.dart';
import '../main.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'admin/admin_home_screen.dart';
import 'bookmarks_screen.dart';
import 'combinations_screen.dart';
import 'lessons_screen.dart';
import 'mistakes_screen.dart';
import 'notifications_screen.dart';
import 'practice_setup_screen.dart';
import 'search_screen.dart';
import 'simulation_setup_screen.dart';
import 'subjects_screen.dart';
import 'study/countdown_card.dart';
import 'study/study_hub_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final profile = state.profile!;
    final progress = state.progress;
    final attempts = progress?.attempts ?? const <Attempt>[];
    final readiness = ExamEngine.readiness(attempts);
    final weak = ExamEngine.weakestSubjects(attempts);
    final best = progress?.bestSimulation;

    final actions = <({IconData icon, String label, Color color, Widget page})>[
      (icon: Icons.fact_check_outlined, label: t('tests'), color: AppColors.blue, page: const PracticeSetupScreen()),
      if (profile.can('lessons'))
        (icon: Icons.play_circle_outline, label: t('lessons'), color: AppColors.violet, page: const LessonsScreen()),
      if (profile.can('simulation'))
        (icon: Icons.timer_outlined, label: t('unt_simulator'), color: AppColors.cyan, page: const SimulationSetupScreen()),
      (icon: Icons.menu_book_outlined, label: t('subjects'), color: AppColors.gold, page: const SubjectsScreen()),
      (icon: Icons.alt_route, label: t('combinations'), color: AppColors.success, page: const CombinationsScreen()),
      (icon: Icons.error_outline, label: t('mistakes'), color: AppColors.danger, page: const MistakesScreen()),
      (icon: Icons.bookmark_outline, label: t('bookmarks'), color: AppColors.warning, page: const BookmarksScreen()),
      (icon: Icons.search, label: t('search'), color: AppColors.violet, page: const SearchScreen()),
      (icon: Icons.auto_awesome, label: t('study_tools'), color: AppColors.cyan, page: const StudyHubScreen()),
    ];

    return RefreshIndicator(
      onRefresh: () => state.syncAll(),
      child: CustomScrollView(slivers: [
        SliverAppBar(
          backgroundColor: Colors.transparent,
          floating: true,
          titleSpacing: 16,
          title: const Row(children: [BrandLogo(size: 34), SizedBox(width: 10), BrandTitle(fontSize: 20)]),
          actions: [
            IconButton(
              tooltip: t('notifications'),
              onPressed: () => _open(context, const NotificationsScreen()),
              icon: Badge(
                isLabelVisible: state.unreadNotifications > 0,
                label: Text('${state.unreadNotifications}'),
                child: const Icon(Icons.notifications_none),
              ),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList.list(children: [
            GlassCard(
              gradient: LinearGradient(colors: [
                AppColors.purple.withValues(alpha: 0.35),
                AppColors.blue.withValues(alpha: 0.18),
              ]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.purple,
                    child: Text(profile.displayName.characters.first.toUpperCase(),
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(
                          child: Text(profile.displayName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        ),
                        if (profile.isAdmin) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified, color: AppColors.gold, size: 18),
                        ],
                      ]),
                      const SizedBox(height: 4),
                      Text('${t('best_score')}: ${best ?? '—'} / ${state.content.examMaxScore}',
                          style: const TextStyle(color: AppColors.textDim)),
                      if (readiness > 0) ...[
                        const SizedBox(height: 6),
                        _LevelChip(readiness: readiness),
                      ],
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: Text(t('readiness'), style: const TextStyle(color: AppColors.textDim))),
                  Text('${(readiness * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 8),
                GlowProgress(value: readiness),
              ]),
            ),
            const SizedBox(height: 14),
            const CountdownCard(),
            if (profile.isAdmin) ...[
              const SizedBox(height: 14),
              GlassCard(
                borderColor: AppColors.gold.withValues(alpha: 0.6),
                onTap: () => _open(context, const AdminHomeScreen()),
                child: Row(children: [
                  const Icon(Icons.admin_panel_settings, color: AppColors.gold, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('admin_panel'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(t('admin_panel_hint'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ],
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth > 700 ? 4 : 2;
              final w = (c.maxWidth - 12 * (cols - 1)) / cols;
              return Wrap(spacing: 12, runSpacing: 12, children: [
                for (final a in actions)
                  SizedBox(
                    width: w,
                    child: GlassCard(
                      onTap: () => _open(context, a.page),
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                      child: Column(children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: a.color.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: a.color.withValues(alpha: 0.25), blurRadius: 16)],
                          ),
                          child: Icon(a.icon, color: a.color, size: 28),
                        ),
                        const SizedBox(height: 10),
                        Text(a.label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
              ]);
            }),
            if (weak.isNotEmpty) ...[
              SectionHeader(t('recommendations')),
              for (final w in weak.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RecommendationTile(subjectId: w.key, accuracy: w.value),
                ),
            ],
            SectionHeader(t('main_subjects'), action: t('all'), onAction: () => _open(context, const SubjectsScreen())),
            _SubjectPreview(subjects: state.content.subjects.take(6).toList()),
          ]),
        ),
      ]),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.readiness});
  final double readiness;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final (label, color) = readiness >= 0.85
        ? (t('level_gold'), AppColors.gold)
        : readiness >= 0.65
            ? (t('level_silver'), const Color(0xFFC9D3E6))
            : (t('level_bronze'), const Color(0xFFE3A06B));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.star_rounded, color: color, size: 16),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
      ]),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({required this.subjectId, required this.accuracy});
  final String subjectId;
  final double accuracy;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final s = state.content.subject(subjectId);
    if (s == null) return const SizedBox.shrink();
    return GlassCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeSetupScreen(initialSubject: s.id))),
      child: Row(children: [
        SubjectBadge(icon: s.icon, color: s.color, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.title(state.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(t('recommend_practice', {'p': (accuracy * 100).round()}),
                style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
          ]),
        ),
        const Icon(Icons.play_arrow_rounded, color: AppColors.cyan),
      ]),
    );
  }
}

class _SubjectPreview extends StatelessWidget {
  const _SubjectPreview({required this.subjects});
  final List<Subject> subjects;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 700 ? 3 : 2;
      final w = (c.maxWidth - 12 * (cols - 1)) / cols;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final s in subjects)
          SizedBox(
            width: w,
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SubjectDetailScreen(subject: s))),
              child: Row(children: [
                SubjectBadge(icon: s.icon, color: s.color, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.title(state.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    FutureBuilder<int>(
                      future: state.content.questionCount(s.id, state.lang),
                      builder: (context, snap) => Text(
                        context.tr('n_questions', {'n': snap.data ?? '…'}),
                        style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
      ]);
    });
  }
}
