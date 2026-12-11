import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/study_logic.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'notes_screen.dart';

/// Study calendar: month view with planned study tasks per day (add, tick off, delete) and the
/// days on which tests were completed.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = StudyLogic.startOfMonth(DateTime.now());
  DateTime _day = StudyLogic.startOfDay(DateTime.now());

  Future<void> _addPlan() async {
    final t = context.tr;
    final state = AppScope.read(context);
    final title = TextEditingController();
    String? subject;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${t('plan_add')} · ${t.date(_day)}'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  autofocus: true,
                  decoration: InputDecoration(labelText: t('plan_title')),
                ),
                const SizedBox(height: 10),
                SubjectFilter(value: subject, onChanged: (v) => setLocal(() => subject = v), allLabel: t('any')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
          ],
        ),
      ),
    );
    final text = title.text.trim();
    title.dispose();
    if (ok != true || text.isEmpty) return;
    await state.study?.addPlan(StudyLogic.dayKey(_day), text, subjectId: subject);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final study = state.study;
    final planned = study?.plannedDays ?? const <String>{};
    final active = {for (final a in state.progress?.attempts ?? const []) StudyLogic.dayKey(a.finishedAt)};
    final exam = study?.examDate;
    final first = _month;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final lead = first.weekday - 1;
    final plans = study?.plansOn(StudyLogic.dayKey(_day)) ?? const [];
    final today = StudyLogic.startOfDay(DateTime.now());
    return AppPage(
      title: t('study_calendar'),
      floating: FloatingActionButton(
        backgroundColor: AppColors.purple,
        onPressed: _addPlan,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        children: [
          GlassCard(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${t('month_${_month.month}')} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (var w = 1; w <= 7; w++)
                      Expanded(
                        child: Text(
                          t('weekday_$w'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                    for (var d = 1; d <= daysInMonth; d++)
                      Builder(
                        builder: (_) {
                          final date = DateTime(first.year, first.month, d);
                          final key = StudyLogic.dayKey(date);
                          final selected = date == _day;
                          final isExam = exam != null && StudyLogic.dayKey(exam) == key;
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _day = date),
                            child: Container(
                              margin: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: selected ? AppColors.primaryGradient : null,
                                border: Border.all(
                                  color: isExam
                                      ? AppColors.gold
                                      : (date == today ? AppColors.cyan : Colors.transparent),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$d',
                                    style: TextStyle(fontWeight: date == today ? FontWeight.w900 : FontWeight.w500),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (planned.contains(key)) const _Dot(AppColors.warning),
                                      if (active.contains(key)) const _Dot(AppColors.success),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _Dot(AppColors.warning),
                        const SizedBox(width: 4),
                        Text(t('legend_plan'), style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _Dot(AppColors.success),
                        const SizedBox(width: 4),
                        Text(t('legend_tests'), style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                    if (exam != null)
                      Text('▢ ${t('legend_exam')}', style: const TextStyle(fontSize: 11, color: AppColors.gold)),
                  ],
                ),
              ],
            ),
          ),
          SectionHeader(t.date(_day)),
          if (plans.isEmpty) Text(t('plans_empty'), style: const TextStyle(color: AppColors.textDim)),
          for (final p in plans)
            GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: CheckboxListTile(
                value: p['done'] as bool? ?? false,
                onChanged: (_) async {
                  await study?.togglePlan(p['id'] as String);
                  setState(() {});
                },
                title: Text(
                  p['title'] as String,
                  style: TextStyle(decoration: (p['done'] as bool? ?? false) ? TextDecoration.lineThrough : null),
                ),
                subtitle: p['subject_id'] == null
                    ? null
                    : Text(state.content.subject(p['subject_id'] as String)?.title(state.lang) ?? ''),
                secondary: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await study?.deletePlan(p['id'] as String);
                    setState(() {});
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
