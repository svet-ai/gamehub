import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../logic/exam_engine.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class PracticeSetupScreen extends StatefulWidget {
  const PracticeSetupScreen({super.key, this.initialSubject, this.initialTopic});
  final String? initialSubject;
  final String? initialTopic;

  @override
  State<PracticeSetupScreen> createState() => _PracticeSetupScreenState();
}

class _PracticeSetupScreenState extends State<PracticeSetupScreen> {
  String? _subjectId;
  String? _topicId;
  Difficulty? _difficulty;
  int _count = 10;
  bool _timer = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _subjectId = widget.initialSubject;
    _topicId = widget.initialTopic;
  }

  Future<void> _start() async {
    final state = AppScope.read(context);
    final t = context.tr;
    final s = state.content.subject(_subjectId ?? '');
    if (s == null) return;
    setState(() => _starting = true);
    final pool = await state.content.questions(s.id, state.lang);
    final engine = ExamEngine();
    final seen = state.history?.lastSeen;
    var picked = engine.pick(pool, count: _count, topicId: _topicId, difficulty: _difficulty, lastSeen: seen);
    if (!mounted) return;
    setState(() => _starting = false);
    if (picked.isEmpty) {
      final anyMatch = engine.pick(pool, count: 1, topicId: _topicId, difficulty: _difficulty).isNotEmpty;
      showSnack(context, t(anyMatch ? 'rotation_all_seen' : 'no_questions_filter'), error: true);
      return;
    }
    if (picked.length < _count && seen != null) {
      showSnack(context, t('rotation_fewer', {'n': picked.length}));
    }
    picked = picked.take(_count).toList();
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
        sections: [QuizSection(s, picked)],
        mode: TestMode.practice,
        lang: s.contentLang(state.lang),
        timeLimitSeconds: _timer ? picked.length * 90 : null,
        instantFeedback: true,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final subject = state.content.subject(_subjectId ?? '');
    return AppPage(
      title: t('practice_tests'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        SectionHeader(t('choose_subject')),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in state.content.subjects)
            ChoiceChip(
              avatar: Icon(iconByName(s.icon), size: 18, color: Color(s.color)),
              label: Text(s.title(state.lang)),
              selected: s.id == _subjectId,
              onSelected: (_) => setState(() {
                _subjectId = s.id;
                _topicId = null;
              }),
            ),
        ]),
        if (subject != null) ...[
          SectionHeader(t('topic')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(label: Text(t('all_topics')), selected: _topicId == null, onSelected: (_) => setState(() => _topicId = null)),
            for (final topic in subject.topics)
              ChoiceChip(
                label: Text(topic.title(state.lang)),
                selected: _topicId == topic.id,
                onSelected: (_) => setState(() => _topicId = topic.id),
              ),
          ]),
        ],
        SectionHeader(t('difficulty')),
        Wrap(spacing: 8, children: [
          ChoiceChip(label: Text(t('any')), selected: _difficulty == null, onSelected: (_) => setState(() => _difficulty = null)),
          for (final d in Difficulty.values)
            ChoiceChip(label: Text(t.difficulty(d)), selected: _difficulty == d, onSelected: (_) => setState(() => _difficulty = d)),
        ]),
        SectionHeader(t('question_count')),
        Wrap(spacing: 8, children: [
          for (final n in const [5, 10, 20, 30, 40])
            ChoiceChip(label: Text('$n'), selected: _count == n, onSelected: (_) => setState(() => _count = n)),
        ]),
        const SizedBox(height: 8),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: SwitchListTile(
            value: _timer,
            onChanged: (v) => setState(() => _timer = v),
            title: Text(t('use_timer')),
            subtitle: Text(t('timer_hint'), style: const TextStyle(color: AppColors.textDim)),
          ),
        ),
        const SizedBox(height: 22),
        GradientButton(
          label: t('start'),
          icon: Icons.play_arrow_rounded,
          loading: _starting,
          onPressed: subject == null ? null : _start,
        ),
      ]),
    );
  }
}
