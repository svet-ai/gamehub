import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// UNT countdown: days, hours and minutes left until the exam date the student set.
class CountdownCard extends StatefulWidget {
  const CountdownCard({super.key});

  @override
  State<CountdownCard> createState() => _CountdownCardState();
}

class _CountdownCardState extends State<CountdownCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _pick() async {
    final state = AppScope.read(context);
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: state.study?.examDate ?? now.add(const Duration(days: 90)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    await state.study?.setExamDate(DateTime(picked.year, picked.month, picked.day, 9));
    state.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final exam = state.study?.examDate;
    if (exam == null) {
      return GlassCard(
        key: const ValueKey('countdown_card'),
        onTap: _pick,
        child: Row(
          children: [
            const Icon(Icons.hourglass_bottom, color: AppColors.gold, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Text(t('countdown_set'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const Icon(Icons.edit_calendar_outlined),
          ],
        ),
      );
    }
    final left = StudyLogic.countdown(exam, DateTime.now());
    Widget box(int v, String label) => Expanded(
      child: Column(
        children: [
          Text('$v', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
        ],
      ),
    );
    return GlassCard(
      key: const ValueKey('countdown_card'),
      onTap: _pick,
      gradient: LinearGradient(
        colors: [AppColors.gold.withValues(alpha: 0.25), AppColors.purple.withValues(alpha: 0.15)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_bottom, color: AppColors.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('countdown_title', {'d': t.date(exam)}),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const Icon(Icons.edit_calendar_outlined, size: 18),
            ],
          ),
          const SizedBox(height: 10),
          if (left == Duration.zero)
            Text(
              t('countdown_today'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.gold),
            )
          else
            Row(
              children: [
                box(left.inDays, t('days')),
                box(left.inHours % 24, t('hours')),
                box(left.inMinutes % 60, t('minutes')),
              ],
            ),
        ],
      ),
    );
  }
}
