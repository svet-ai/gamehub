import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../bookmarks_screen.dart';
import '../mistakes_screen.dart';
import '../practice_setup_screen.dart';
import 'answer_sheet_screen.dart';
import 'arena_screen.dart';
import 'calculator_screen.dart';
import 'calendar_screen.dart';
import 'compare_screen.dart';
import 'countdown_card.dart';
import 'custom_test_screen.dart';
import 'daily_challenge_screen.dart';
import 'flashcards_screen.dart';
import 'formulas_screen.dart';
import 'library_screen.dart';
import 'mind_maps_screen.dart';
import 'notes_screen.dart';
import 'periodic_table_screen.dart';
import 'prediction_screen.dart';
import 'reports_screen.dart';
import 'speed_mode_screen.dart';
import 'study_tracker_screen.dart';

/// All offline study tools in one place.
class StudyHubScreen extends StatelessWidget {
  const StudyHubScreen({super.key});

  static List<({IconData icon, String key, Color color, Widget Function() page})> tools() => [
    (icon: Icons.calculate_outlined, key: 'calculator', color: AppColors.cyan, page: () => const CalculatorScreen()),
    (icon: Icons.science_outlined, key: 'periodic_table', color: AppColors.success, page: () => const PeriodicTableScreen()),
    (icon: Icons.today, key: 'daily_challenge', color: AppColors.gold, page: () => const DailyChallengeScreen()),
    (icon: Icons.account_tree_outlined, key: 'mind_maps', color: AppColors.violet, page: () => const MindMapsScreen()),
    (icon: Icons.grid_on, key: 'answer_sheet', color: AppColors.cyan, page: () => const AnswerSheetSetupScreen()),
    (icon: Icons.local_library_outlined, key: 'e_library', color: AppColors.blue, page: () => const LibraryScreen()),
    (icon: Icons.bolt, key: 'speed_mode', color: AppColors.warning, page: () => const SpeedModeScreen()),
    (
      icon: Icons.timer_outlined,
      key: 'study_tracker',
      color: AppColors.success,
      page: () => const StudyTrackerScreen(),
    ),
    (
      icon: Icons.auto_graph,
      key: 'adaptive_practice',
      color: AppColors.violet,
      page: () => const PracticeSetupScreen(adaptive: true),
    ),
    (icon: Icons.insights, key: 'predicted_score', color: AppColors.gold, page: () => const PredictionScreen()),
    (icon: Icons.bookmark_outline, key: 'bookmarks', color: AppColors.warning, page: () => const BookmarksScreen()),
    (
      icon: Icons.exposure_neg_2,
      key: 'fifty_fifty_mode',
      color: AppColors.cyan,
      page: () => const PracticeSetupScreen(fiftyFifty: true),
    ),
    (
      icon: Icons.calendar_month_outlined,
      key: 'study_calendar',
      color: AppColors.blue,
      page: () => const CalendarScreen(),
    ),
    (icon: Icons.compare_arrows, key: 'subject_compare', color: AppColors.violet, page: () => const CompareScreen()),
    (icon: Icons.tune, key: 'custom_test', color: AppColors.success, page: () => const CustomTestScreen()),
    (icon: Icons.summarize_outlined, key: 'reports', color: AppColors.cyan, page: () => const ReportsScreen()),
    (icon: Icons.error_outline, key: 'mistakes', color: AppColors.danger, page: () => const MistakesScreen()),
    (icon: Icons.style_outlined, key: 'flashcards', color: AppColors.gold, page: () => const FlashcardsScreen()),
    (icon: Icons.functions, key: 'formulas', color: AppColors.blue, page: () => const FormulasScreen()),
    (icon: Icons.sticky_note_2_outlined, key: 'notes', color: AppColors.warning, page: () => const NotesScreen()),
    (
      icon: Icons.sports_esports_outlined,
      key: 'exam_arena',
      color: AppColors.danger,
      page: () => const ArenaSetupScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final items = tools();
    return AppPage(
      title: t('study_tools'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const CountdownCard(),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth > 700 ? 4 : 3;
              final w = (c.maxWidth - 10 * (cols - 1)) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final it in items)
                    SizedBox(
                      width: w,
                      child: GlassCard(
                        key: ValueKey('tool_${it.key}'),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => it.page())),
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                        child: Column(
                          children: [
                            Icon(it.icon, color: it.color, size: 28),
                            const SizedBox(height: 8),
                            Text(
                              t(it.key),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
