import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/account_requests.dart';
import '../../services/admin_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../auth/request_account_screen.dart';
import 'admin_widgets.dart';

/// Account requests sent from the login screen on this device: approve (creates the student
/// account) or reject.
class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  String _status = AccountRequests.pending;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Online: fetch the latest requests from the shared database.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final admin = AppScope.read(context).admin;
      if (admin == null || !admin.online) return;
      try {
        await admin.refresh(force: true);
      } catch (e) {
        if (mounted) showSnack(context, context.tr.error(e), error: true);
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _approve(Map<String, dynamic> r) async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    String? level;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(t('request_approve')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('request_approve_confirm', {'u': r['username']})),
              const SizedBox(height: 12),
              DropdownButton<String?>(
                value: level,
                isExpanded: true,
                dropdownColor: AppColors.navy2,
                hint: Text(t('unt_level')),
                items: [
                  DropdownMenuItem(value: null, child: Text(t('unt_level_none'))),
                  for (final l in AdminService.untLevels) DropdownMenuItem(value: l, child: Text(t('unt_level_$l'))),
                ],
                onChanged: (v) => setLocal(() => level = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('request_approve'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _run(() => admin.approveRequest(r['id'] as String, untLevel: level), 'request_approved_done');
  }

  Future<void> _reject(Map<String, dynamic> r) async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('request_reject')),
        content: TextField(
          controller: reason,
          decoration: InputDecoration(labelText: t('reason')),
          maxLength: 200,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('request_reject')),
          ),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (ok != true) return;
    await _run(() => admin.rejectRequest(r['id'] as String, reason: text), 'request_rejected_done');
  }

  Future<void> _run(Future<void> Function() action, String doneKey) async {
    final t = context.tr;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showSnack(context, t(doneKey));
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final admin = state.admin;
    if (admin == null) {
      return AppPage(
        title: t('admin_requests'),
        body: EmptyView(message: t('err_ADMIN_ONLY')),
      );
    }
    final rows = admin.requests(status: _status);
    return AppPage(
      title: t('admin_requests'),
      actions: [
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(14),
            child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final s in const [AccountRequests.pending, AccountRequests.approved, AccountRequests.rejected])
                ChoiceChip(
                  label: Text(t('request_status_$s')),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(t('requests_device_note'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
          const SizedBox(height: 12),
          if (rows.isEmpty) EmptyView(message: t('requests_empty'), icon: Icons.inbox_outlined),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, color: AppColors.cyan),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${r['full_name'] ?? ''}  @${r['username']}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${t('created_at')}: ${fmtTs(t, r['created_at'])}',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                        ),
                        if (r['school'] != null)
                          Text('${t('school')}: ${r['school']}', style: const TextStyle(fontSize: 12)),
                        if (r['grade'] != null)
                          Text('${t('grade')}: ${r['grade']}', style: const TextStyle(fontSize: 12)),
                        if (r['contact'] != null)
                          Text('${t('request_contact')}: ${r['contact']}', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    if (r['message'] != null) ...[
                      const SizedBox(height: 6),
                      Text('«${r['message']}»', style: const TextStyle(fontStyle: FontStyle.italic)),
                    ],
                    const SizedBox(height: 8),
                    RequestStatusChip(status: r['status'] as String, reason: r['reason'] as String?),
                    if (r['decided_by'] != null)
                      Text(
                        '${r['decided_by']} · ${fmtTs(t, r['decided_at'])}',
                        style: const TextStyle(color: AppColors.textDim, fontSize: 12),
                      ),
                    if (r['status'] == AccountRequests.pending) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: ValueKey('approve_${r['id']}'),
                              style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                              onPressed: _busy ? null : () => _approve(r),
                              icon: const Icon(Icons.check),
                              label: Text(t('request_approve')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                                side: const BorderSide(color: AppColors.danger),
                              ),
                              onPressed: _busy ? null : () => _reject(r),
                              icon: const Icon(Icons.close),
                              label: Text(t('request_reject')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
