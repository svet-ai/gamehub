import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';
import 'result_screen.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final ids = state.progress?.bookmarks ?? const <String>{};
    return AppPage(
      title: t('bookmarks'),
      body: FutureBuilder<Map<String, Question>>(
        future: state.content.questionsById(ids, state.lang),
        builder: (context, snap) {
          if (!snap.hasData) return const LoadingView();
          final qs = snap.data!.values.toList();
          if (qs.isEmpty) return EmptyView(message: t('no_bookmarks'), icon: Icons.bookmark_outline);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            GradientButton(
              label: t('practice_bookmarks'),
              icon: Icons.play_arrow_rounded,
              onPressed: () {
                final bySubject = <String, List<Question>>{};
                for (final q in qs.take(40)) {
                  bySubject.putIfAbsent(q.subjectId, () => []).add(q);
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => QuizScreen(
                    sections: [
                      for (final e in bySubject.entries)
                        if (state.content.subject(e.key) != null) QuizSection(state.content.subject(e.key)!, e.value),
                    ],
                    mode: TestMode.practice,
                    lang: state.lang,
                    instantFeedback: true,
                  ),
                ));
              },
            ),
            const SizedBox(height: 14),
            for (final q in qs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: QuestionReviewCard(
                  question: q,
                  trailing: IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: t('bookmark_remove'),
                    onPressed: () async {
                      await state.progress?.toggleBookmark(q.id);
                      state.refresh();
                    },
                    icon: const Icon(Icons.bookmark_remove_outlined),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
