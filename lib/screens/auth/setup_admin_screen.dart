import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../main.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'change_password_screen.dart';
import 'login_screen.dart';

/// Shown only on the very first start, when the device has no accounts yet: the person setting up
/// the app creates the administrator. No credentials are built into the app; afterwards accounts
/// are created only by administrators and there is no self-registration.
class SetupAdminScreen extends StatefulWidget {
  const SetupAdminScreen({super.key});

  @override
  State<SetupAdminScreen> createState() => _SetupAdminScreenState();
}

class _SetupAdminScreenState extends State<SetupAdminScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).setupAdmin(_username.text, _password.text);
    } catch (e) {
      if (mounted) setState(() => _error = context.tr.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Align(alignment: Alignment.centerRight, child: LanguageSwitcher()),
                  const SizedBox(height: 12),
                  const Center(child: BrandLogo(size: 84)),
                  const SizedBox(height: 16),
                  const Center(child: BrandTitle()),
                  const SizedBox(height: 28),
                  GlassCard(
                    padding: const EdgeInsets.all(22),
                    child: Form(
                      key: _form,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(t('setup_title'), style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 6),
                        Text(t('setup_hint'), style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _username,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(labelText: t('username'), prefixIcon: const Icon(Icons.person_outline)),
                          validator: (v) => (v == null || v.trim().isEmpty) ? t('err_required') : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: t('password'),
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
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirm,
                          obscureText: _obscure,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(labelText: t('confirm_password'), prefixIcon: const Icon(Icons.lock_outline)),
                          validator: (v) => v != _password.text ? t('err_password_mismatch') : null,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(_error!, style: const TextStyle(color: AppColors.danger)),
                        ],
                        const SizedBox(height: 22),
                        GradientButton(label: t('setup_create'), icon: Icons.admin_panel_settings, loading: _busy, onPressed: _submit),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
