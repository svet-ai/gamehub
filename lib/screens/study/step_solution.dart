import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Opens the step-by-step solution of a question.
class StepSolutionButton extends StatelessWidget {
  const StepSolutionButton({super.key, required this.question});
  final Question question;

  @override
  Widget build(BuildContext context) {
    final steps = StudyLogic.solutionSteps(question.explanation);
    if (steps.isEmpty) return const SizedBox.shrink();
    return OutlinedButton.icon(
      onPressed: () => showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.navy2,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => StepSolutionSheet(question: question),
      ),
      icon: const Icon(Icons.format_list_numbered),
      label: Text(context.tr('step_by_step')),
    );
  }
}

/// Shows the correct answer and the explanation one step at a time.
class StepSolutionSheet extends StatefulWidget {
  const StepSolutionSheet({super.key, required this.question});
  final Question question;

  @override
  State<StepSolutionSheet> createState() => _StepSolutionSheetState();
}

class _StepSolutionSheetState extends State<StepSolutionSheet> {
  int _shown = 1;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final q = widget.question;
    final steps = StudyLogic.solutionSteps(q.explanation);
    final done = _shown >= steps.length;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(t('step_by_step'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(q.text, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          for (var i = 0; i < _shown && i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: AppColors.purple,
                      child: Text('${i + 1}', style: const TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(steps[i], style: const TextStyle(height: 1.4))),
                  ],
                ),
              ),
            ),
          if (done)
            GlassCard(
              borderColor: AppColors.success,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('answer'),
                    style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  for (final c in q.correct) Text('✓ ${q.options[c]}'),
                ],
              ),
            )
          else
            GradientButton(
              label: t('next_step', {'n': _shown + 1, 'total': steps.length}),
              icon: Icons.arrow_downward,
              onPressed: () => setState(() => _shown++),
            ),
        ],
      ),
    );
  }
}
