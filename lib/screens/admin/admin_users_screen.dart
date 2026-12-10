import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../auth/change_password_screen.dart';
import 'admin_user_detail_screen.dart';
import 'admin_widgets.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _search = TextEditingController();
  DateTimeRange? _range;
  String? _status;
  String? _role;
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

  Future<List<Map<String, dynamic>>> _load() => AppScope.read(context).admin!.users(
        search: _search.text,
        status: _status,
        role: _role,
        from: _range?.start,
        to: endExclusive(_range),
      );

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return AppPage(
      title: t('admin_users'),
      floating: FloatingActionButton.extended(
        backgroundColor: AppColors.purple,
        onPressed: () async {
          final created = await showDialog<bool>(context: context, builder: (_) => const UserFormDialog());
          if (created == true) _reload();
        },
        icon: const Icon(Icons.person_add),
        label: Text(t('create_student')),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: [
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
              value: _status,
              underline: const SizedBox.shrink(),
              dropdownColor: AppColors.navy2,
              hint: Text(t('status')),
              items: [
                DropdownMenuItem(value: null, child: Text(t('all_statuses'))),
                DropdownMenuItem(value: 'active', child: Text(t('status_active'))),
                DropdownMenuItem(value: 'blocked', child: Text(t('status_blocked'))),
              ],
              onChanged: (v) {
                _status = v;
                _reload();
              },
            ),
            DropdownButton<String?>(
              value: _role,
              underline: const SizedBox.shrink(),
              dropdownColor: AppColors.navy2,
              hint: Text(t('role')),
              items: [
                DropdownMenuItem(value: null, child: Text(t('all_roles'))),
                DropdownMenuItem(value: 'student', child: Text(t('role_student'))),
                DropdownMenuItem(value: 'admin', child: Text(t('role_admin'))),
              ],
              onChanged: (v) {
                _role = v;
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
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('found_n', {'n': rows.length}), style: const TextStyle(color: AppColors.textDim)),
              const SizedBox(height: 8),
              AdminTable(
                columns: [
                  t('username'), t('full_name'), t('role'), t('status'), t('created_at'), t('last_login'),
                  t('login_count'), t('total_time'), t('current_session'), t('tests_completed'), t('avg_unt_score'),
                ],
                rows: [
                  for (final r in rows)
                    [
                      '${r['online'] == true ? '● ' : ''}${r['username']}',
                      r['full_name']?.toString() ?? '—',
                      r['role'] == 'admin' ? t('role_admin') : t('role_student'),
                      r['status'] == 'blocked' ? t('status_blocked') : t('status_active'),
                      fmtTs(t, r['created_at']),
                      fmtTs(t, r['last_login_at']),
                      '${r['login_count'] ?? 0}',
                      fmtSecs(r['total_seconds']),
                      r['current_session_start'] == null
                          ? '—'
                          : '${fmtTs(t, r['current_session_start'])} (${fmtSecs(r['current_session_seconds'])})',
                      '${r['tests_completed'] ?? 0}',
                      r['avg_simulation']?.toString() ?? '—',
                    ],
                ],
                onTap: (i) async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminUserDetailScreen(user: rows[i])));
                  _reload();
                },
              ),
            ]);
          },
        ),
      ]),
    );
  }
}

/// Create a student (or another admin) or edit an existing account.
class UserFormDialog extends StatefulWidget {
  const UserFormDialog({super.key, this.user});
  final Map<String, dynamic>? user;

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _username = TextEditingController(text: widget.user?['username'] as String?);
  late final _fullName = TextEditingController(text: widget.user?['full_name'] as String?);
  late final _school = TextEditingController(text: widget.user?['school'] as String?);
  late final _grade = TextEditingController(text: widget.user?['grade'] as String?);
  final _password = TextEditingController();
  String _role = 'student';
  bool _busy = false;
  String? _error;

  bool get _isNew => widget.user == null;

  @override
  void dispose() {
    for (final c in [_username, _fullName, _school, _grade, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final admin = AppScope.read(context).admin!;
    try {
      if (_isNew) {
        await admin.createUser(
          username: _username.text.trim(),
          password: _password.text,
          fullName: _fullName.text.trim(),
          school: _school.text.trim(),
          grade: _grade.text.trim(),
          role: _role,
        );
      } else {
        await admin.updateUser(
          widget.user!['id'] as String,
          username: _username.text.trim(),
          fullName: _fullName.text.trim(),
          school: _school.text.trim(),
          grade: _grade.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = context.tr.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return AlertDialog(
      title: Text(_isNew ? t('create_student') : t('edit_account')),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: _username,
                decoration: InputDecoration(labelText: t('username'), helperText: t('username_rules')),
                validator: (v) => RegExp(r'^[A-Za-z0-9_.-]{3,32}$').hasMatch(v?.trim() ?? '') ? null : t('err_INVALID_USERNAME'),
              ),
              const SizedBox(height: 10),
              if (_isNew) ...[
                TextFormField(
                  controller: _password,
                  decoration: InputDecoration(labelText: t('temporary_password'), helperText: t('password_rules')),
                  validator: (v) {
                    final p = ChangePasswordRules.problem(v ?? '');
                    return p == null ? null : t(p);
                  },
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(controller: _fullName, decoration: InputDecoration(labelText: t('full_name'))),
              const SizedBox(height: 10),
              TextFormField(controller: _school, decoration: InputDecoration(labelText: t('school'))),
              const SizedBox(height: 10),
              TextFormField(controller: _grade, decoration: InputDecoration(labelText: t('grade'))),
              if (_isNew) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _role,
                  decoration: InputDecoration(labelText: t('role')),
                  items: [
                    DropdownMenuItem(value: 'student', child: Text(t('role_student'))),
                    DropdownMenuItem(value: 'admin', child: Text(t('role_admin'))),
                  ],
                  onChanged: (v) => setState(() => _role = v ?? 'student'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t('cancel'))),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(t('save')),
        ),
      ],
    );
  }
}
