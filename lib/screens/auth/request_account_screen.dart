import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/account_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'change_password_screen.dart';

/// "Request an account" form on the login screen. The request is saved on this device and waits
/// for an administrator; students never get an account without approval.
class RequestAccountScreen extends StatefulWidget {
  const RequestAccountScreen({super.key});

  @override
  State<RequestAccountScreen> createState() => _RequestAccountScreenState();
}

class _RequestAccountScreenState extends State<RequestAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  final _school = TextEditingController();
  final _grade = TextEditingController();
  final _contact = TextEditingController();
  final _message = TextEditingController();
  final _statusName = TextEditingController();
  final _statusPassword = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  Map<String, dynamic>? _sent;
  Map<String, dynamic>? _status;
  bool _statusChecked = false;

  @override
  void dispose() {
    for (final c in [_fullName, _username, _password, _password2, _school, _grade, _contact, _message, _statusName, _statusPassword]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await AppScope.read(context).requests.submit(
        username: _username.text,
        password: _password.text,
        fullName: _fullName.text,
        school: _school.text,
        grade: _grade.text,
        contact: _contact.text,
        message: _message.text,
      );
      if (mounted) setState(() => _sent = r);
    } catch (e) {
      if (mounted) setState(() => _error = context.tr.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkStatus() async {
    final requests = AppScope.read(context).requests;
    try {
      final r = await requests.status(_statusName.text, _statusPassword.text);
      if (!mounted) return;
      setState(() {
        _status = r == null ? null : AccountRequests.publicRequest(r);
        _statusChecked = true;
      });
    } catch (e) {
      if (mounted) showSnack(context, context.tr.error(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return AppPage(
      title: t('request_account'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_sent != null)
            GlassCard(
              borderColor: AppColors.success,
              child: Column(
                children: [
                  const Icon(Icons.mark_email_read_outlined, color: AppColors.success, size: 48),
                  const SizedBox(height: 10),
                  Text(
                    t('request_sent'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t('request_sent_hint', {'u': _sent!['username']}),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textDim),
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    label: t('back_to_login'),
                    icon: Icons.login,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            )
          else
            GlassCard(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(t('request_hint'), style: const TextStyle(color: AppColors.textDim)),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _fullName,
                      decoration: InputDecoration(
                        labelText: t('full_name'),
                        prefixIcon: const Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2) ? t('err_required') : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _username,
                      decoration: InputDecoration(
                        labelText: t('username'),
                        helperText: t('username_rules'),
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      validator: (v) => RegExp(r'^[A-Za-z0-9_.-]{3,32}$').hasMatch(v?.trim() ?? '')
                          ? null
                          : t('err_INVALID_USERNAME'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: t('password'),
                        helperText: t('password_rules'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) {
                        final p = ChangePasswordRules.problem(v ?? '');
                        return p == null ? null : t(p);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password2,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: t('confirm_password'),
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (v) => v == _password.text ? null : t('err_password_mismatch'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _school,
                            decoration: InputDecoration(labelText: t('school')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 110,
                          child: TextFormField(
                            controller: _grade,
                            decoration: InputDecoration(labelText: t('grade')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contact,
                      decoration: InputDecoration(
                        labelText: t('request_contact'),
                        prefixIcon: const Icon(Icons.contact_phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _message,
                      maxLines: 3,
                      maxLength: 300,
                      decoration: InputDecoration(labelText: t('request_message')),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: AppColors.danger)),
                    ],
                    const SizedBox(height: 14),
                    GradientButton(label: t('request_submit'), icon: Icons.send, loading: _busy, onPressed: _submit),
                  ],
                ),
              ),
            ),
          SectionHeader(t('request_check_status')),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _statusName,
                        onSubmitted: (_) => _checkStatus(),
                        decoration: InputDecoration(labelText: t('username'), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(onPressed: _checkStatus, child: Text(t('check'))),
                  ],
                ),
                if (AppScope.of(context).online) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _statusPassword,
                    obscureText: true,
                    onSubmitted: (_) => _checkStatus(),
                    decoration: InputDecoration(labelText: t('request_status_password'), isDense: true),
                  ),
                ],
                if (_statusChecked) ...[
                  const SizedBox(height: 12),
                  if (_status == null)
                    Text(t('request_none'), style: const TextStyle(color: AppColors.textDim))
                  else
                    RequestStatusChip(status: _status!['status'] as String, reason: _status!['reason'] as String?),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RequestStatusChip extends StatelessWidget {
  const RequestStatusChip({super.key, required this.status, this.reason});
  final String status;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final (color, icon) = switch (status) {
      AccountRequests.approved => (AppColors.success, Icons.check_circle_outline),
      AccountRequests.rejected => (AppColors.danger, Icons.cancel_outlined),
      _ => (AppColors.warning, Icons.hourglass_top),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(
              t('request_status_$status'),
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        if (reason != null && reason!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('${t('reason')}: $reason', style: const TextStyle(color: AppColors.textDim)),
          ),
      ],
    );
  }
}
