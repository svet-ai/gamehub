import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import 'admin_logs_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_questions_screen.dart';
import 'admin_users_screen.dart';

/// Administrator dashboard. Every number here comes from admin-only RPCs that re-check the role server-side.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Future<Map<String, dynamic>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.read(context).admin?.overview();
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    if (state.admin == null) return AppPage(title: t('admin_panel'), body: EmptyView(message: t('err_ADMIN_ONLY')));
    return AppPage(
      title: t('admin_panel'),
      actions: [IconButton(onPressed: () => setState(() => _future = state.admin!.overview()), icon: const Icon(Icons.refresh))],
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: () => setState(() => _future = state.admin!.overview()));
          if (!snap.hasData) return const LoadingView();
          final o = snap.data!;
          String n(String k) => '${o[k] ?? 0}';
          List<ChartPoint> series(String k) => [
                for (final e in (o[k] as List? ?? const []))
                  ChartPoint((e as Map)['day'].toString(), (e['count'] as num).toDouble()),
              ];
          final answers = (o['answers_total'] as num?)?.toInt() ?? 0;
          final correct = (o['correct_total'] as num?)?.toInt() ?? 0;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            Wrap(spacing: 10, runSpacing: 10, children: [
              _NavButton(icon: Icons.people_alt_outlined, label: t('admin_users'), onTap: () => _open(const AdminUsersScreen())),
              _NavButton(icon: Icons.quiz_outlined, label: t('admin_questions'), onTap: () => _open(const AdminQuestionsScreen())),
              _NavButton(icon: Icons.history, label: t('admin_logs'), onTap: () => _open(const AdminLogsScreen())),
              _NavButton(icon: Icons.campaign_outlined, label: t('admin_notifications'), onTap: () => _open(const AdminNotificationsScreen())),
            ]),
            SectionHeader(t('account_stats')),
            StatGrid(children: [
              StatTile(label: t('total_accounts'), value: n('total_accounts'), icon: Icons.groups_outlined),
              StatTile(label: t('active_accounts'), value: n('active_accounts'), icon: Icons.verified_user_outlined, color: AppColors.success),
              StatTile(label: t('blocked_accounts'), value: n('blocked_accounts'), icon: Icons.block, color: AppColors.danger),
              StatTile(label: t('new_accounts_7d'), value: n('new_accounts_7d'), icon: Icons.person_add_alt, color: AppColors.cyan),
              StatTile(label: t('online_now'), value: n('online_now'), icon: Icons.wifi_tethering, color: AppColors.gold),
            ]),
            SectionHeader(t('learning_analytics')),
            StatGrid(children: [
              StatTile(label: t('tests_completed'), value: n('tests_total'), icon: Icons.assignment_turned_in_outlined),
              StatTile(label: t('questions_answered'), value: '$answers', icon: Icons.quiz_outlined, color: AppColors.blue),
              StatTile(label: t('correct'), value: '$correct', icon: Icons.check_circle_outline, color: AppColors.success),
              StatTile(label: t('incorrect'), value: '${answers - correct}', icon: Icons.cancel_outlined, color: AppColors.danger),
              StatTile(label: t('avg_unt_score'), value: '${o['avg_simulation'] ?? '—'}', icon: Icons.school_outlined, color: AppColors.gold),
              StatTile(label: t('questions_in_bank'), value: n('questions_total'), icon: Icons.storage, color: AppColors.violet),
            ]),
            SectionHeader(t('logins_30d')),
            GlassCard(child: ColumnChartView(points: series('logins_by_day'))),
            SectionHeader(t('tests_30d')),
            GlassCard(child: ColumnChartView(points: series('tests_by_day'))),
            SectionHeader(t('popular_subjects')),
            GlassCard(
              child: Builder(builder: (context) {
                final list = (o['popular_subjects'] as List? ?? const []).cast<Map>();
                if (list.isEmpty) return Text(t('no_data_yet'), style: const TextStyle(color: AppColors.textDim));
                final maxV = (list.first['answers'] as num).toDouble();
                return BarListView(items: [
                  for (final e in list)
                    BarItem(
                      state.content.subject(e['subject_id'] as String)?.title(state.lang) ?? e['subject_id'] as String,
                      (e['answers'] as num) / maxV,
                      '${e['answers']}',
                      Color(state.content.subject(e['subject_id'] as String)?.color ?? 0xFF7B3FF2),
                    ),
                ]);
              }),
            ),
            SectionHeader(t('questions_by_subject')),
            GlassCard(
              child: Column(children: [
                for (final s in state.content.subjects)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      SubjectBadge(icon: s.icon, color: s.color, size: 28),
                      const SizedBox(width: 10),
                      Expanded(child: Text(s.title(state.lang))),
                      Text('${(o['questions_by_subject'] as Map?)?[s.id] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 170,
        child: GlassCard(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(icon, color: AppColors.cyan),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
      );
}
