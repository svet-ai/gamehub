import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/admin_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../auth/change_password_screen.dart';
import 'admin_users_screen.dart';
import 'admin_widgets.dart';

/// One account: management actions, sessions, login/logout history and learning analytics.
class AdminUserDetailScreen extends StatefulWidget {
  const AdminUserDetailScreen({super.key, required this.user});
  final Map<String, dynamic> user;

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  late Map<String, dynamic> _user = widget.user;
  Future<Map<String, dynamic>>? _detail;
  bool _busy = false;

  String get _id => _user['id'] as String;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _detail ??= AppScope.read(context).admin!.userDetail(_id);
  }

  Future<void> _refreshUser() async {
    final admin = AppScope.read(context).admin!;
    final rows = await admin.users(search: _user['username'] as String);
    final match = rows.where((r) => r['id'] == _id);
    if (match.isNotEmpty && mounted) setState(() => _user = match.first);
    if (mounted) setState(() => _detail = admin.userDetail(_id));
  }

  Future<void> _run(Future<void> Function() action, String doneKey) async {
    final t = context.tr;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showSnack(context, t(doneKey));
      await _refreshUser();
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final pw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('reset_password')),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: InputDecoration(labelText: t('temporary_password'), helperText: t('password_rules')),
            validator: (v) {
              final p = ChangePasswordRules.problem(v ?? '');
              return p == null ? null : t(p);
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, controller.text);
            },
            child: Text(t('save')),
          ),
        ],
      ),
    );
    if (pw != null) await _run(() => admin.resetPassword(_id, pw), 'password_reset_done');
  }

  Future<void> _permissions() async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    final current = Map<String, dynamic>.from((_user['permissions'] as Map?) ?? const {});
    final values = {
      for (final k in const ['simulation', 'lessons', 'leaderboard', 'show_on_leaderboard']) k: current[k] as bool? ?? true,
    };
    final result = await showDialog<Map<String, bool>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(t('permissions')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final k in values.keys)
              SwitchListTile(
                value: values[k]!,
                title: Text(t('perm_$k')),
                onChanged: (v) => setLocal(() => values[k] = v),
              ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, values), child: Text(t('save'))),
          ],
        ),
      ),
    );
    if (result != null) await _run(() => admin.setPermissions(_id, result), 'saved');
  }

  Future<void> _untLevel() async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    String? level = _user['unt_level'] as String?;
    final target = TextEditingController(text: _user['target_score']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(t('unt_level')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            RadioGroup<String?>(
              groupValue: level,
              onChanged: (v) => setLocal(() => level = v),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                RadioListTile<String?>(value: null, title: Text(t('unt_level_none'))),
                for (final l in AdminService.untLevels) RadioListTile<String?>(value: l, title: Text(t('unt_level_$l'))),
              ]),
            ),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: t('target_score'), helperText: '0–140'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
          ],
        ),
      ),
    );
    final score = int.tryParse(target.text.trim());
    target.dispose();
    if (ok == true) await _run(() => admin.setUntLevel(_id, level: level, targetScore: score), 'saved');
  }

  Future<void> _exportLearning() async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    try {
      final data = await admin.exportData(userIds: {_id});
      final uri = await FilePicker.saveFile(
        fileName: 'elanplair_${_user['username']}.json',
        bytes: Uint8List.fromList(utf8.encode(jsonEncode(data))),
        mimeType: 'application/json',
      );
      if (mounted && uri != null) showSnack(context, t('backup_exported', {'n': 1}));
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final admin = state.admin!;
    final blocked = _user['status'] == 'blocked';
    final isSelf = _id == state.profile?.id;
    return DefaultTabController(
      length: 3,
      child: AppPage(
        title: _user['username'] as String,
        bottom: TabBar(
          indicatorColor: AppColors.cyan,
          tabs: [Tab(text: t('learning_analytics')), Tab(text: t('sessions')), Tab(text: t('login_history'))],
        ),
        actions: [
          if (_busy) const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'edit':
                  final ok = await showDialog<bool>(context: context, builder: (_) => UserFormDialog(user: _user));
                  if (ok == true) await _refreshUser();
                case 'password':
                  await _resetPassword();
                case 'block':
                  if (await confirm(context, blocked ? t('unblock_confirm') : t('block_confirm'), danger: !blocked)) {
                    await _run(() => admin.setBlocked(_id, !blocked), blocked ? 'unblocked' : 'blocked');
                  }
                case 'permissions':
                  await _permissions();
                case 'unt_level':
                  await _untLevel();
                case 'export':
                  await _exportLearning();
                case 'role':
                  final toAdmin = _user['role'] != 'admin';
                  if (await confirm(context, toAdmin ? t('make_admin_confirm') : t('make_student_confirm'))) {
                    await _run(() => admin.setRole(_id, toAdmin ? 'admin' : 'student'), 'saved');
                  }
                case 'delete':
                  if (await confirm(context, t('delete_confirm', {'u': _user['username']}), confirmLabel: t('delete'), danger: true)) {
                    try {
                      await admin.deleteUser(_id);
                      if (context.mounted) Navigator.of(context).pop();
                    } catch (e) {
                      if (context.mounted) showSnack(context, t.error(e), error: true);
                    }
                  }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(t('edit_account'))),
              PopupMenuItem(value: 'password', child: Text(t('reset_password'))),
              PopupMenuItem(value: 'permissions', child: Text(t('permissions'))),
              PopupMenuItem(value: 'unt_level', child: Text(t('unt_level'))),
              PopupMenuItem(value: 'export', child: Text(t('export_learning'))),
              if (!isSelf) PopupMenuItem(value: 'block', child: Text(blocked ? t('unblock') : t('block'))),
              if (!isSelf) PopupMenuItem(value: 'role', child: Text(_user['role'] == 'admin' ? t('make_student') : t('make_admin'))),
              if (!isSelf) PopupMenuItem(value: 'delete', child: Text(t('delete'), style: const TextStyle(color: AppColors.danger))),
            ],
          ),
        ],
        body: FutureBuilder<Map<String, dynamic>>(
          future: _detail,
          builder: (context, snap) {
            if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _refreshUser);
            if (!snap.hasData) return const LoadingView();
            final d = snap.data!;
            return TabBarView(children: [
              _LearningTab(user: _user, learning: Map<String, dynamic>.from(d['learning'] as Map)),
              _SessionsTab(sessions: (d['sessions'] as List).cast<Map>()),
              _EventsTab(events: (d['events'] as List).cast<Map>()),
            ]);
          },
        ),
      ),
    );
  }
}

class _LearningTab extends StatelessWidget {
  const _LearningTab({required this.user, required this.learning});
  final Map<String, dynamic> user;
  final Map<String, dynamic> learning;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final answered = (learning['answered'] as num?)?.toInt() ?? 0;
    final correct = (learning['correct'] as num?)?.toInt() ?? 0;
    final subjects = (learning['subjects'] as List).cast<Map>();
    final progress = (learning['progress'] as List).cast<Map>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(user['full_name']?.toString() ?? user['username'] as String,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(spacing: 16, runSpacing: 4, children: [
            Text('${t('role')}: ${user['role'] == 'admin' ? t('role_admin') : t('role_student')}'),
            Text('${t('status')}: ${user['status'] == 'blocked' ? t('status_blocked') : t('status_active')}',
                style: TextStyle(color: user['status'] == 'blocked' ? AppColors.danger : AppColors.success)),
            Text('${t('created_at')}: ${fmtTs(t, user['created_at'])}'),
            Text('${t('created_by')}: ${user['created_by_username'] ?? '—'}'),
            Text('${t('last_login')}: ${fmtTs(t, user['last_login_at'])}'),
            Text('${t('login_count')}: ${user['login_count'] ?? 0}'),
            Text('${t('total_time')}: ${fmtSecs(user['total_seconds'])}'),
            Text('${t('unt_level')}: ${user['unt_level'] == null ? t('unt_level_none') : t('unt_level_${user['unt_level']}')}'
                '${user['target_score'] == null ? '' : ' · ${t('target_score')}: ${user['target_score']}'}',
                style: const TextStyle(color: AppColors.cyan)),
            if (user['must_change_password'] == true) Text(t('awaiting_password_change'), style: const TextStyle(color: AppColors.warning)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      StatGrid(children: [
        StatTile(label: t('tests_completed'), value: '${learning['tests'] ?? 0}', icon: Icons.assignment_turned_in_outlined),
        StatTile(label: t('questions_answered'), value: '$answered', icon: Icons.quiz_outlined, color: AppColors.blue),
        StatTile(label: t('correct'), value: '$correct', icon: Icons.check_circle_outline, color: AppColors.success),
        StatTile(label: t('incorrect'), value: '${answered - correct}', icon: Icons.cancel_outlined, color: AppColors.danger),
        StatTile(label: t('avg_unt_score'), value: '${learning['avg_simulation'] ?? '—'}', icon: Icons.school_outlined, color: AppColors.gold),
        StatTile(label: t('study_time'), value: fmtSecs(learning['study_seconds']), icon: Icons.timer_outlined, color: AppColors.violet),
      ]),
      SectionHeader(t('progress_over_time')),
      GlassCard(
        child: progress.isEmpty
            ? Text(t('no_data_yet'), style: const TextStyle(color: AppColors.textDim))
            : LineChartView(maxY: 100, valueSuffix: '%', points: [
                for (final p in progress)
                  ChartPoint(fmtTs(t, p['at']), ((p['max'] as num) == 0 ? 0 : (p['score'] as num) * 100 / (p['max'] as num)).toDouble()),
              ]),
      ),
      SectionHeader(t('most_studied_subjects')),
      GlassCard(
        child: subjects.isEmpty
            ? Text(t('no_data_yet'), style: const TextStyle(color: AppColors.textDim))
            : BarListView(items: [
                for (final s in subjects)
                  BarItem(
                    '${state.content.subject(s['subject_id'] as String)?.title(state.lang) ?? s['subject_id']} · ${s['answers']}',
                    (s['answers'] as num) == 0 ? 0 : (s['correct'] as num) / (s['answers'] as num),
                    '${((s['correct'] as num) * 100 / ((s['answers'] as num) == 0 ? 1 : (s['answers'] as num))).round()}%',
                    Color(state.content.subject(s['subject_id'] as String)?.color ?? 0xFF7B3FF2),
                  ),
              ]),
      ),
    ]);
  }
}

class _SessionsTab extends StatelessWidget {
  const _SessionsTab({required this.sessions});
  final List<Map> sessions;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    if (sessions.isEmpty) return EmptyView(message: t('no_data_yet'));
    return ListView(padding: const EdgeInsets.all(16), children: [
      AdminTable(
        columns: [t('session_start'), t('session_end'), t('duration'), t('end_reason'), t('device'), t('platform'), t('app_version')],
        rows: [
          for (final s in sessions)
            [
              fmtTs(t, s['started_at']),
              s['ended_at'] == null ? t('active_now') : fmtTs(t, s['ended_at']),
              fmtSecs(s['duration_seconds']),
              s['end_reason']?.toString() ?? '—',
              s['device']?.toString() ?? '—',
              s['platform']?.toString() ?? '—',
              s['app_version']?.toString() ?? '—',
            ],
        ],
      ),
    ]);
  }
}

class _EventsTab extends StatelessWidget {
  const _EventsTab({required this.events});
  final List<Map> events;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    if (events.isEmpty) return EmptyView(message: t('no_data_yet'));
    return ListView(padding: const EdgeInsets.all(16), children: [
      AdminTable(
        columns: [t('date'), t('event'), t('device'), t('platform')],
        rows: [
          for (final e in events)
            [fmtTs(t, e['at']), t('event_${e['event']}'), e['device']?.toString() ?? '—', e['platform']?.toString() ?? '—'],
        ],
      ),
    ]);
  }
}
