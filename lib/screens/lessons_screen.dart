import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'practice_setup_screen.dart';

class LessonsScreen extends StatelessWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final groups = [
      for (final s in state.content.subjects) (subject: s, lessons: state.content.lessons(s.id, state.lang)),
    ].where((g) => g.lessons.isNotEmpty).toList();
    return AppPage(
      title: t('lessons'),
      body: groups.isEmpty
          ? EmptyView(message: t('no_lessons'))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              for (final g in groups) ...[
                SectionHeader(g.subject.title(state.lang)),
                for (final l in g.lessons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonDetailScreen(lesson: l))),
                      child: Row(children: [
                        SubjectBadge(icon: g.subject.icon, color: g.subject.color, size: 38),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                        const Icon(Icons.chevron_right, color: AppColors.textDim),
                      ]),
                    ),
                  ),
              ],
            ]),
    );
  }
}

class LessonDetailScreen extends StatelessWidget {
  const LessonDetailScreen({super.key, required this.lesson});
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final s = state.content.subject(lesson.subjectId);
    final lines = lesson.body.split('\n').where((l) => l.trim().isNotEmpty).toList();
    return AppPage(
      title: s?.title(state.lang) ?? t('lessons'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < lines.length; i++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + i * 120),
                builder: (context, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: child)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (lines[i].startsWith('•')) ...[
                      Container(
                        margin: const EdgeInsets.only(top: 7, right: 10),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
                      ),
                    ],
                    Expanded(
                      child: Text(lines[i].replaceFirst(RegExp(r'^•\s*'), ''),
                          style: const TextStyle(fontSize: 16, height: 1.45)),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 20),
        GradientButton(
          label: t('practice_topic'),
          icon: Icons.fact_check_outlined,
          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
              builder: (_) => PracticeSetupScreen(initialSubject: lesson.subjectId, initialTopic: lesson.topicId))),
        ),
      ]),
    );
  }
}
