import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../logic/exam_engine.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

/// Full UNT simulation: History of Kazakhstan, Reading literacy, Mathematical literacy + two profile subjects.
class SimulationSetupScreen extends StatefulWidget {
  const SimulationSetupScreen({super.key});

  @override
  State<SimulationSetupScreen> createState() => _SimulationSetupScreenState();
}

class _SimulationSetupScreenState extends State<SimulationSetupScreen> {
  String? _combinationId;
  bool _starting = false;

  Future<void> _start() async {
    final state = AppScope.read(context);
    final t = context.tr;
    final combo = state.content.combinations.firstWhere((c) => c.id == _combinationId);
    setState(() => _starting = true);
    final engine = ExamEngine();
    final sections = <QuizSection>[];
    final subjects = [
      ...state.content.compulsory,
      state.content.subject(combo.subjectA)!,
      state.content.subject(combo.subjectB)!,
    ];
    var required = 0;
    for (final s in subjects) {
      final pool = await state.content.questions(s.id, state.lang);
      final picked = engine.buildSection(s, pool,
          profileFormat: state.content.profileFormat, lastSeen: state.history?.lastSeen);
      required += s.untQuestions;
      if (picked.isNotEmpty) sections.add(QuizSection(s, picked));
    }
    if (!mounted) return;
    setState(() => _starting = false);
    final total = sections.fold<int>(0, (n, s) => n + s.questions.length);
    if (total == 0) {
      showSnack(context, t('no_questions_filter'), error: true);
      return;
    }
    if (total < required) {
      final go = await confirm(context, t('simulation_partial', {'n': total, 'r': required}), confirmLabel: t('start'));
      if (!go || !mounted) return;
    }
    final fullSeconds = state.content.examMinutes * 60;
    final limit = max(600, (fullSeconds * total / required).round());
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
        sections: sections,
        mode: TestMode.simulation,
        lang: state.lang,
        timeLimitSeconds: limit,
        combinationId: combo.id,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final c = state.content;
    return AppPage(
      title: t('unt_simulator'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        GlassCard(
          gradient: LinearGradient(colors: [AppColors.blue.withValues(alpha: 0.3), AppColors.purple.withValues(alpha: 0.2)]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.timer_outlined, color: AppColors.cyan),
              const SizedBox(width: 8),
              Text(t('exam_format'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
            const SizedBox(height: 10),
            Text(t('exam_format_desc', {'m': c.examMinutes, 'p': c.examMaxScore}), style: const TextStyle(height: 1.4)),
            const SizedBox(height: 10),
            for (final s in c.compulsory)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• ${s.title(state.lang)} — ${t('unt_format', {'q': s.untQuestions, 'p': s.untMaxPoints})}',
                    style: const TextStyle(color: AppColors.textDim)),
              ),
            Text('• ${t('two_profile_subjects')}', style: const TextStyle(color: AppColors.textDim)),
          ]),
        ),
        SectionHeader(t('choose_combination')),
        for (final combo in c.combinations)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              borderColor: combo.id == _combinationId ? AppColors.cyan : null,
              onTap: () => setState(() => _combinationId = combo.id),
              child: Row(children: [
                Icon(combo.id == _combinationId ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: combo.id == _combinationId ? AppColors.cyan : AppColors.textDim),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${c.subject(combo.subjectA)?.title(state.lang)} + ${c.subject(combo.subjectB)?.title(state.lang)}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (combo.note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(pickLang(combo.note, state.lang), style: const TextStyle(color: AppColors.warning, fontSize: 12)),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        const SizedBox(height: 12),
        GradientButton(
          label: t('start_simulation'),
          icon: Icons.play_arrow_rounded,
          loading: _starting,
          onPressed: _combinationId == null ? null : _start,
        ),
      ]),
    );
  }
}
