import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';
import 'result_screen.dart';
import 'study/notes_screen.dart';

/// Mistakes notebook: every wrongly answered question until it is answered correctly or dismissed,
/// with a subject filter and the student's own note for each mistake.
class MistakesScreen extends StatefulWidget {
  const MistakesScreen({super.key});

  @override
  State<MistakesScreen> createState() => _MistakesScreenState();
}

class _MistakesScreenState extends State<MistakesScreen> {
  String? _subject;

  Future<void> _editNote(String questionId) async {
    final t = context.tr;
    final state = AppScope.read(context);
    final c = TextEditingController(text: state.study?.mistakeNote(questionId) ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('mistake_note')),
        content: TextField(controller: c, maxLines: 5, minLines: 2, decoration: InputDecoration(hintText: t('mistake_note_hint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
        ],
      ),
    );
    final text = c.text;
    c.dispose();
    if (ok == true) {
      await state.study?.setMistakeNote(questionId, text);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final open = (state.progress?.openMistakes ?? const []).where((m) => _subject == null || m.subjectId == _subject).toList();
    return AppPage(
      title: t('mistakes'),
      body: FutureBuilder<Map<String, Question>>(
        future: state.content.questionsById(open.map((m) => m.questionId), state.lang),
        builder: (context, snap) {
          if (!snap.hasData) return const LoadingView();
          final byId = snap.data!;
          final items = open.where((m) => byId.containsKey(m.questionId)).toList();
          final filter = SubjectFilter(value: _subject, onChanged: (v) => setState(() => _subject = v));
          if (items.isEmpty) {
            return Column(children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: filter),
              Expanded(child: EmptyView(message: t('no_mistakes'), icon: Icons.celebration_outlined)),
            ]);
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            filter,
            const SizedBox(height: 10),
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
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: t('mistake_note'),
                        onPressed: () => _editNote(m.questionId),
                        icon: Icon(state.study?.mistakeNote(m.questionId) == null ? Icons.edit_note : Icons.sticky_note_2,
                            color: AppColors.warning),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: t('mark_learned'),
                        onPressed: () async {
                          await state.progress?.resolveMistake(m.questionId);
                          state.refresh();
                        },
                        icon: const Icon(Icons.done_all, color: AppColors.success),
                      ),
                    ]),
                  ),
                  if (state.study?.mistakeNote(m.questionId) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text('✎ ${state.study!.mistakeNote(m.questionId)}', style: const TextStyle(color: AppColors.warning)),
                    ),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
