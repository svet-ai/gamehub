import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../main.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/download_app.dart';
import '../../widgets/common.dart';
import 'request_account_screen.dart';

/// Sign-in. There is intentionally no direct sign-up: a student can only send an account request,
/// and an administrator approves it.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).login(_username.text, _password.text);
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
    final forced = state.forcedLogoutReason;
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
                  const SizedBox(height: 6),
                  Text(t('tagline'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(t('tagline_steps'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.violet, fontStyle: FontStyle.italic)),
                  const SizedBox(height: 28),
                  GlassCard(
                    padding: const EdgeInsets.all(22),
                    child: Form(
                      key: _form,
                      child: AutofillGroup(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text(t('login_title'), style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _username,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(labelText: t('username'), prefixIcon: const Icon(Icons.person_outline)),
                            validator: (v) => (v == null || v.trim().isEmpty) ? t('err_required') : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            obscureText: _obscure,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: t('password'),
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) => (v == null || v.isEmpty) ? t('err_required') : null,
                          ),
                          if (_error != null || forced != null) ...[
                            const SizedBox(height: 14),
                            Text(_error ?? t(forced!), style: const TextStyle(color: AppColors.danger)),
                          ],
                          const SizedBox(height: 22),
                          GradientButton(label: t('sign_in'), icon: Icons.login, loading: _busy, onPressed: _submit),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    key: const ValueKey('request_account_button'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cyan,
                      side: const BorderSide(color: AppColors.cyan),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RequestAccountScreen())),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: Text(t('request_account')),
                  ),
                  if (kIsWeb) ...[const SizedBox(height: 10), const DownloadAppButton()],
                  const SizedBox(height: 14),
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.admin_panel_settings_outlined, color: AppColors.cyan),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t('no_signup_note'), style: const TextStyle(color: AppColors.textDim, fontSize: 13))),
                    ]),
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

class LanguageSwitcher extends StatelessWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SegmentedButton<String>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        selectedBackgroundColor: AppColors.purple,
        side: const BorderSide(color: AppColors.glassBorder),
      ),
      segments: const [
        ButtonSegment(value: 'kk', label: Text('ҚАЗ')),
        ButtonSegment(value: 'ru', label: Text('РУС')),
        ButtonSegment(value: 'en', label: Text('ENG')),
      ],
      selected: {state.lang},
      onSelectionChanged: (s) => state.setLang(s.first),
    );
  }
}
