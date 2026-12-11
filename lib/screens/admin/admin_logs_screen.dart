import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'admin_widgets.dart';

/// Administrative audit log and login/logout history, searchable with date filters.
class AdminLogsScreen extends StatelessWidget {
  const AdminLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return DefaultTabController(
      length: 2,
      child: AppPage(
        title: t('admin_logs'),
        bottom: TabBar(indicatorColor: AppColors.cyan, tabs: [Tab(text: t('audit_log')), Tab(text: t('login_history'))]),
        body: const TabBarView(children: [_AuditTab(), _LoginTab()]),
      ),
    );
  }
}

class _AuditTab extends StatefulWidget {
  const _AuditTab();
  @override
  State<_AuditTab> createState() => _AuditTabState();
}

class _AuditTabState extends State<_AuditTab> {
  final _search = TextEditingController();
  DateTimeRange? _range;
  String? _action;
  Future<List<Map<String, dynamic>>>? _future;

  static const actions = [
    'account_created', 'account_updated', 'password_reset', 'account_blocked', 'account_unblocked', 'account_deleted',
    'permissions_changed', 'role_changed', 'question_created', 'question_updated', 'question_deleted',
    'questions_imported', 'notification_sent', 'admin_login', 'admin_password_changed', 'bootstrap_admin',
    'request_submitted', 'request_approved', 'request_rejected', 'unt_level_changed', 'data_exported', 'data_imported',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() => AppScope.read(context)
      .admin!
      .audit(search: _search.text, action: _action, from: _range?.start, to: endExclusive(_range));

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return ListView(padding: const EdgeInsets.all(16), children: [
      FilterBar(
        search: _search,
        onSearch: _reload,
        range: _range,
        onRange: (r) {
          _range = r;
          _reload();
        },
        extra: [
          DropdownButton<String?>(
            value: _action,
            underline: const SizedBox.shrink(),
            dropdownColor: AppColors.navy2,
            hint: Text(t('action')),
            items: [
              DropdownMenuItem(value: null, child: Text(t('all_actions'))),
              for (final a in actions) DropdownMenuItem(value: a, child: Text(t('audit_$a'))),
            ],
            onChanged: (v) {
              _action = v;
              _reload();
            },
          ),
        ],
      ),
      const SizedBox(height: 12),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _reload);
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(40), child: LoadingView());
          final rows = snap.data!;
          if (rows.isEmpty) return EmptyView(message: t('nothing_found'));
          return AdminTable(
            columns: [t('date'), t('administrator'), t('action'), t('target'), t('details')],
            rows: [
              for (final r in rows)
                [
                  fmtTs(t, r['at']),
                  r['admin_username']?.toString() ?? '—',
                  t('audit_${r['action']}'),
                  r['target_username']?.toString() ?? '—',
                  (r['details'] as Map?)?.entries.map((e) => '${e.key}: ${e.value}').join(', ') ?? '',
                ],
            ],
          );
        },
      ),
    ]);
  }
}

class _LoginTab extends StatefulWidget {
  const _LoginTab();
  @override
  State<_LoginTab> createState() => _LoginTabState();
}

class _LoginTabState extends State<_LoginTab> {
  final _search = TextEditingController();
  DateTimeRange? _range;
  String? _event;
  bool _adminsOnly = false;
  Future<List<Map<String, dynamic>>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() => AppScope.read(context).admin!.authEvents(
        search: _search.text,
        event: _event,
        from: _range?.start,
        to: endExclusive(_range),
        adminsOnly: _adminsOnly,
      );

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return ListView(padding: const EdgeInsets.all(16), children: [
      FilterBar(
        search: _search,
        onSearch: _reload,
        range: _range,
        onRange: (r) {
          _range = r;
          _reload();
        },
        extra: [
          DropdownButton<String?>(
            value: _event,
            underline: const SizedBox.shrink(),
            dropdownColor: AppColors.navy2,
            hint: Text(t('event')),
            items: [
              DropdownMenuItem(value: null, child: Text(t('all_events'))),
              for (final e in const ['login', 'login_failed', 'logout', 'password_changed', 'test_practice', 'test_simulation', 'test_mistakes', 'test_speed', 'test_daily', 'test_custom', 'test_sheet', 'test_arena'])
                DropdownMenuItem(value: e, child: Text(t('event_$e'))),
            ],
            onChanged: (v) {
              _event = v;
              _reload();
            },
          ),
          FilterChip(
            label: Text(t('admins_only')),
            selected: _adminsOnly,
            onSelected: (v) {
              _adminsOnly = v;
              _reload();
            },
          ),
        ],
      ),
      const SizedBox(height: 12),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _reload);
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(40), child: LoadingView());
          final rows = snap.data!;
          if (rows.isEmpty) return EmptyView(message: t('nothing_found'));
          return AdminTable(
            columns: [t('date'), t('username'), t('role'), t('event'), t('device'), t('platform')],
            rows: [
              for (final r in rows)
                [
                  fmtTs(t, r['at']),
                  r['username']?.toString() ?? '—',
                  r['role'] == 'admin' ? t('role_admin') : t('role_student'),
                  t('event_${r['event']}'),
                  r['device']?.toString() ?? '—',
                  r['platform']?.toString() ?? '—',
                ],
            ],
          );
        },
      ),
    ]);
  }
}
