import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../quiz_screen.dart';

/// Daily challenge: the same 10 mixed questions all day, one attempt per day, with a streak.
class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  bool _loading = false;

  Future<void> _start() async {
    final state = AppScope.read(context);
    final t = context.tr;
    setState(() => _loading = true);
    final pool = <Question>[];
    for (final s in state.content.subjects) {
      pool.addAll(await state.content.questions(s.id, state.lang));
    }
    final today = DateTime.now();
    final picked = StudyLogic.dailyChallenge(pool, today, state.profile!.id);
    if (!mounted) return;
    setState(() => _loading = false);
    if (picked.isEmpty) {
      showSnack(context, t('no_questions_filter'), error: true);
      return;
    }
    final bySubject = <String, List<Question>>{};
    for (final q in picked) {
      bySubject.putIfAbsent(q.subjectId, () => []).add(q);
    }
    final key = StudyLogic.dayKey(today);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          sections: [
            for (final e in bySubject.entries)
              if (state.content.subject(e.key) != null) QuizSection(state.content.subject(e.key)!, e.value),
          ],
          mode: TestMode.daily,
          lang: state.lang,
          instantFeedback: true,
          onFinished: (a) => state.study!.saveDaily(key, a.correctCount, a.totalQuestions),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final study = state.study;
    final today = StudyLogic.dayKey(DateTime.now());
    final result = study?.dailyResult(today);
    final streak = StudyLogic.streak(study?.dailyDays ?? const {}, DateTime.now());
    final last = [for (var i = 6; i >= 0; i--) StudyLogic.dayKey(DateTime.now().subtract(Duration(days: i)))];
    return AppPage(
      title: t('daily_challenge'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          GlassCard(
            gradient: LinearGradient(
              colors: [AppColors.gold.withValues(alpha: 0.3), AppColors.purple.withValues(alpha: 0.15)],
            ),
            child: Column(
              children: [
                const Icon(Icons.local_fire_department, color: AppColors.gold, size: 46),
                Text(
                  t('streak_days', {'n': streak}),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final d in last)
                      Column(
                        children: [
                          Icon(
                            study?.dailyResult(d) != null ? Icons.check_circle : Icons.circle_outlined,
                            color: study?.dailyResult(d) != null ? AppColors.success : AppColors.textDim,
                          ),
                          Text(d.substring(8), style: const TextStyle(fontSize: 11, color: AppColors.textDim)),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (result != null)
            GlassCard(
              borderColor: AppColors.success,
              child: Column(
                children: [
                  Text(t('daily_done'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text(
                    '${result['correct']} / ${result['total']}',
                    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
                  ),
                  Text(t('daily_come_back'), style: const TextStyle(color: AppColors.textDim)),
                ],
              ),
            )
          else ...[
            Text(t('daily_hint'), style: const TextStyle(color: AppColors.textDim)),
            const SizedBox(height: 14),
            GradientButton(label: t('start'), icon: Icons.play_arrow_rounded, loading: _loading, onPressed: _start),
          ],
        ],
      ),
    );
  }
}
