import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';
import 'result_screen.dart';

/// Mistakes notebook: every wrongly answered question until it is answered correctly or dismissed.
class MistakesScreen extends StatelessWidget {
  const MistakesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final open = state.progress?.openMistakes ?? const [];
    return AppPage(
      title: t('mistakes'),
      body: FutureBuilder<Map<String, Question>>(
        future: state.content.questionsById(open.map((m) => m.questionId), state.lang),
        builder: (context, snap) {
          if (!snap.hasData) return const LoadingView();
          final byId = snap.data!;
          final items = open.where((m) => byId.containsKey(m.questionId)).toList();
          if (items.isEmpty) return EmptyView(message: t('no_mistakes'), icon: Icons.celebration_outlined);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            GradientButton(
              label: t('practice_mistakes_n', {'n': items.length}),
              icon: Icons.replay,
              onPressed: () {
                final bySubject = <String, List<Question>>{};
                for (final m in items.take(40)) {
                  bySubject.putIfAbsent(m.subjectId, () => []).add(byId[m.questionId]!);
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => QuizScreen(
                    sections: [
                      for (final e in bySubject.entries)
                        if (state.content.subject(e.key) != null) QuizSection(state.content.subject(e.key)!, e.value),
                    ],
                    mode: TestMode.mistakes,
                    lang: state.lang,
                    instantFeedback: true,
                  ),
                ));
              },
            ),
            const SizedBox(height: 14),
            for (final m in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 6),
                    child: Text(
                      '${state.content.subject(m.subjectId)?.title(state.lang) ?? m.subjectId} · ${t('wrong_times', {'n': m.wrongCount})}',
                      style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                    ),
                  ),
                  QuestionReviewCard(
                    question: byId[m.questionId]!,
                    trailing: IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: t('mark_learned'),
                      onPressed: () async {
                        await state.progress?.resolveMistake(m.questionId);
                        state.refresh();
                      },
                      icon: const Icon(Icons.done_all, color: AppColors.success),
                    ),
                  ),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
