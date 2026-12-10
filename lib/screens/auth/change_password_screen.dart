import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Password policy mirrored from the server (supabase/functions/_shared/common.ts).
class ChangePasswordRules {
  static String? problem(String v) {
    if (v.length < 8) return 'err_PASSWORD_LENGTH';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'[0-9]').hasMatch(v)) return 'err_PASSWORD_WEAK';
    return null;
  }
}

/// Password change. When [forced] (first login with a temporary password) the user cannot leave
/// this screen except by logging out; the server also refuses admin powers until the change is made.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.forced = false});
  final bool forced;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = AppScope.read(context);
    try {
      await state.changePassword(_current.text, _next.text);
      if (!mounted) return;
      showSnack(context, context.tr('password_changed'));
      if (!widget.forced) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = context.tr.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    return AppPage(
      title: t('change_password'),
      actions: [
        if (widget.forced)
          TextButton.icon(onPressed: state.logout, icon: const Icon(Icons.logout), label: Text(t('logout'))),
      ],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: GlassCard(
              padding: const EdgeInsets.all(22),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (widget.forced) ...[
                    Row(children: [
                      const Icon(Icons.shield_outlined, color: AppColors.warning),
                      const SizedBox(width: 10),
                      Expanded(child: Text(t('must_change_password'), style: const TextStyle(color: AppColors.warning))),
                    ]),
                    const SizedBox(height: 18),
                  ],
                  TextFormField(
                    controller: _current,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t('current_password')),
                    validator: (v) => (v == null || v.isEmpty) ? t('err_required') : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _next,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t('new_password'), helperText: t('password_rules')),
                    validator: (v) {
                      final p = ChangePasswordRules.problem(v ?? '');
                      if (p != null) return t(p);
                      if (v == _current.text) return t('err_PASSWORD_SAME');
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _repeat,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t('repeat_password')),
                    validator: (v) => v != _next.text ? t('err_password_mismatch') : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: AppColors.danger)),
                  ],
                  const SizedBox(height: 20),
                  GradientButton(label: t('save'), icon: Icons.check, loading: _busy, onPressed: _submit),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
