import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import 'admin_backup_screen.dart';
import 'admin_logs_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_questions_screen.dart';
import 'admin_requests_screen.dart';
import 'admin_users_screen.dart';

/// Administrator dashboard. Every number here comes from admin-only RPCs that re-check the role server-side.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Future<Map<String, dynamic>>? _future;
  Future<List<Map<String, dynamic>>>? _bank;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.read(context).admin?.overview().then((v) {
      if (mounted) setState(() {}); // online: the request badge uses the freshly downloaded data
      return v;
    });
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    if (state.admin == null) return AppPage(title: t('admin_panel'), body: EmptyView(message: t('err_ADMIN_ONLY')));
    return AppPage(
      title: t('admin_panel'),
      actions: [
        IconButton(
          onPressed: () => setState(() {
            _future = state.admin!.overview();
            _bank = null;
          }),
          icon: const Icon(Icons.refresh),
        ),
      ],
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
              _NavButton(
                icon: Icons.how_to_reg_outlined,
                label: t('admin_requests'),
                badge: state.admin!.pendingRequests,
                onTap: () => _open(const AdminRequestsScreen()),
              ),
              _NavButton(icon: Icons.people_alt_outlined, label: t('admin_users'), onTap: () => _open(const AdminUsersScreen())),
              _NavButton(icon: Icons.quiz_outlined, label: t('admin_questions'), onTap: () => _open(const AdminQuestionsScreen())),
              _NavButton(icon: Icons.history, label: t('admin_logs'), onTap: () => _open(const AdminLogsScreen())),
              _NavButton(icon: Icons.campaign_outlined, label: t('admin_notifications'), onTap: () => _open(const AdminNotificationsScreen())),
              _NavButton(icon: Icons.import_export, label: t('admin_backup'), onTap: () => _open(const AdminBackupScreen())),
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
            SectionHeader(t('bank_target')),
            _BankProgress(future: _bank ??= state.admin!.bankProgress()),
          ]);
        },
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.onTap, this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 170,
        child: GlassCard(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Badge(isLabelVisible: badge > 0, label: Text('$badge'), child: Icon(icon, color: AppColors.cyan)),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
      );
}

/// Progress per subject: unique validated questions (any level) available in every language of
/// the subject, against the target of 2,000.
class _BankProgress extends StatelessWidget {
  const _BankProgress({required this.future});
  final Future<List<Map<String, dynamic>>> future;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return GlassCard(
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snap) {
          if (snap.hasError) return Text(t.error(snap.error!), style: const TextStyle(color: AppColors.danger));
          if (!snap.hasData) return const LoadingView();
          final rows = snap.data!;
          int field(Map r, String k, int d) => (r[k] as num?)?.toInt() ?? d;
          final total = rows.fold<int>(0, (a, r) => a + field(r, 'complete', 0));
          final totalTarget = rows.fold<int>(0, (a, r) => a + field(r, 'target', 2000));
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final r in rows)
              Builder(builder: (_) {
                final sid = r['subject_id'] as String;
                final done = (r['complete'] as num?)?.toInt() ?? 0;
                final target = (r['target'] as num?)?.toInt() ?? 2000;
                final missing = (r['missing_translation'] as num?)?.toInt() ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(state.content.subject(sid)?.title(state.lang) ?? sid)),
                      Text('$done / $target', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 4),
                    GlowProgress(value: target == 0 ? 0 : done / target, height: 5),
                    if (missing > 0)
                      Text(t('bank_missing_translation', {'n': missing}),
                          style: const TextStyle(color: AppColors.gold, fontSize: 12)),
                  ]),
                );
              }),
            const Divider(),
            Text(t('bank_total', {'n': total, 'target': totalTarget}), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(t('bank_target_hint'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
          ]);
        },
      ),
    );
  }
}
