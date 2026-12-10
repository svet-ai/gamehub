import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'lessons_screen.dart';
import 'practice_setup_screen.dart';

class SubjectsScreen extends StatelessWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    Widget section(String title, List<Subject> list) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionHeader(title),
          for (final s in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SubjectDetailScreen(subject: s))),
                child: Row(children: [
                  SubjectBadge(icon: s.icon, color: s.color),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.title(state.lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 2),
                      FutureBuilder<int>(
                        future: state.content.questionCount(s.id, state.lang),
                        builder: (context, snap) => Text(
                          '${t('n_questions', {'n': snap.data ?? '…'})} · ${t('unt_format', {'q': s.untQuestions, 'p': s.untMaxPoints})}',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                        ),
                      ),
                    ]),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textDim),
                ]),
              ),
            ),
        ]);
    return AppPage(
      title: t('subjects'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        section(t('compulsory_subjects'), state.content.compulsory),
        section(t('profile_subjects'), state.content.profile),
      ]),
    );
  }
}

class SubjectDetailScreen extends StatefulWidget {
  const SubjectDetailScreen({super.key, required this.subject});
  final Subject subject;

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  bool _downloading = false;

  Future<void> _download() async {
    final state = AppScope.read(context);
    final t = context.tr;
    setState(() => _downloading = true);
    try {
      final n = await state.content.refreshSubject(widget.subject.id, state.lang, force: true);
      if (mounted) showSnack(context, t('downloaded_n', {'n': n}));
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final s = widget.subject;
    return AppPage(
      title: s.title(state.lang),
      actions: [
        IconButton(
          tooltip: t('download_offline'),
          onPressed: _downloading || state.client == null ? null : _download,
          icon: _downloading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.download_for_offline_outlined),
        ),
      ],
      body: FutureBuilder<List<Question>>(
        future: state.content.questions(s.id, state.lang),
        builder: (context, snap) {
          if (!snap.hasData) return const LoadingView();
          final qs = snap.data!;
          int count(bool Function(Question) f) => qs.where(f).length;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            GlassCard(
              child: Row(children: [
                SubjectBadge(icon: s.icon, color: s.color, size: 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t('n_questions', {'n': qs.length}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(t('unt_format', {'q': s.untQuestions, 'p': s.untMaxPoints}), style: const TextStyle(color: AppColors.textDim)),
                    if (s.languages.length == 1)
                      Text(t('content_language', {'l': t('lang_${s.languages.first}')}),
                          style: const TextStyle(color: AppColors.cyan, fontSize: 12)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            StatGrid(children: [
              StatTile(label: t('diff_easy'), value: '${count((q) => q.difficulty == Difficulty.easy)}', icon: Icons.looks_one, color: AppColors.success),
              StatTile(label: t('diff_medium'), value: '${count((q) => q.difficulty == Difficulty.medium)}', icon: Icons.looks_two, color: AppColors.warning),
              StatTile(label: t('diff_advanced'), value: '${count((q) => q.difficulty == Difficulty.advanced)}', icon: Icons.looks_3, color: AppColors.danger),
              StatTile(label: t('kind_multiple'), value: '${count((q) => q.kind == QuestionKind.multiple)}', icon: Icons.checklist, color: AppColors.cyan),
            ]),
            const SizedBox(height: 16),
            GradientButton(
              label: t('start_practice'),
              icon: Icons.play_arrow_rounded,
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => PracticeSetupScreen(initialSubject: s.id))),
            ),
            SectionHeader(t('topics')),
            for (final topic in s.topics)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PracticeSetupScreen(initialSubject: s.id, initialTopic: topic.id))),
                  child: Row(children: [
                    const Icon(Icons.topic_outlined, color: AppColors.violet),
                    const SizedBox(width: 12),
                    Expanded(child: Text(topic.title(state.lang))),
                    Text('${count((q) => q.topicId == topic.id)}', style: const TextStyle(color: AppColors.textDim)),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right, color: AppColors.textDim),
                  ]),
                ),
              ),
            if (state.profile?.can('lessons') ?? true) ...[
              SectionHeader(t('lessons')),
              ...state.content.lessons(s.id, state.lang).map((l) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonDetailScreen(lesson: l))),
                      child: Row(children: [
                        const Icon(Icons.play_lesson_outlined, color: AppColors.cyan),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l.title)),
                        const Icon(Icons.chevron_right, color: AppColors.textDim),
                      ]),
                    ),
                  )),
            ],
          ]);
        },
      ),
    );
  }
}
