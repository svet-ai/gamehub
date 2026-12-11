import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import 'notes_screen.dart';

/// Study tracker: a stopwatch for study sessions, a daily goal, and the minutes studied per day
/// (sessions plus time spent in tests).
class StudyTrackerScreen extends StatefulWidget {
  const StudyTrackerScreen({super.key});

  @override
  State<StudyTrackerScreen> createState() => _StudyTrackerScreenState();
}

class _StudyTrackerScreenState extends State<StudyTrackerScreen> {
  DateTime? _started;
  Timer? _timer;
  String? _subject;
  late AppState _state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.read(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_started != null) {
      // Leaving the screen saves the running session.
      _state.study?.addSession(_started!, DateTime.now().difference(_started!).inSeconds, subjectId: _subject);
    }
    super.dispose();
  }

  void _toggle() async {
    if (_started == null) {
      setState(() => _started = DateTime.now());
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    } else {
      _timer?.cancel();
      final start = _started!;
      setState(() => _started = null);
      await _state.study?.addSession(start, DateTime.now().difference(start).inSeconds, subjectId: _subject);
      _state.refresh();
      if (mounted) showSnack(context, context.tr('session_saved'));
    }
  }

  Map<String, int> _secondsByDay(AppState state) {
    final out = Map<String, int>.from(state.study?.sessionSecondsByDay ?? const {});
    for (final a in state.progress?.attempts ?? const <Attempt>[]) {
      final k = StudyLogic.dayKey(a.finishedAt);
      out[k] = (out[k] ?? 0) + a.durationSeconds;
    }
    return out;
  }

  Future<void> _goal() async {
    final t = context.tr;
    final study = _state.study;
    if (study == null) return;
    var value = study.dailyGoalMinutes.toDouble();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(t('daily_goal')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t('n_minutes', {'n': value.round()}),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              Slider(value: value, min: 10, max: 300, divisions: 29, onChanged: (v) => setLocal(() => value = v)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
          ],
        ),
      ),
    );
    if (ok == true) {
      await study.setDailyGoal(value.round());
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final byDay = _secondsByDay(state);
    final today = StudyLogic.dayKey(DateTime.now());
    final goal = state.study?.dailyGoalMinutes ?? 60;
    final todayMin = (byDay[today] ?? 0) ~/ 60;
    final goalDays = {
      for (final e in byDay.entries)
        if (e.value >= goal * 60) e.key,
    };
    final running = _started == null ? 0 : DateTime.now().difference(_started!).inSeconds;
    final last14 = [for (var i = 13; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
    return AppPage(
      title: t('study_tracker'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          GlassCard(
            child: Column(
              children: [
                Text(
                  clock(running),
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                SubjectFilter(value: _subject, onChanged: (v) => setState(() => _subject = v), allLabel: t('any')),
                const SizedBox(height: 12),
                GradientButton(
                  key: const ValueKey('stopwatch_button'),
                  label: _started == null ? t('session_start_btn') : t('session_stop_btn'),
                  icon: _started == null ? Icons.play_arrow : Icons.stop,
                  onPressed: _toggle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            onTap: _goal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t('daily_goal_progress', {'m': todayMin, 'g': goal}),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(Icons.edit, size: 18),
                  ],
                ),
                const SizedBox(height: 8),
                GlowProgress(value: (todayMin / goal).clamp(0, 1).toDouble(), color: AppColors.success),
                const SizedBox(height: 8),
                Text(
                  t('goal_streak', {'n': StudyLogic.streak(goalDays, DateTime.now())}),
                  style: const TextStyle(color: AppColors.gold),
                ),
              ],
            ),
          ),
          SectionHeader(t('minutes_per_day')),
          GlassCard(
            child: ColumnChartView(
              points: [
                for (final d in last14) ChartPoint('${d.day}.${d.month}', (byDay[StudyLogic.dayKey(d)] ?? 0) / 60),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
