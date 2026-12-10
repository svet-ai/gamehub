import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Send an in-app notification (in all three languages) to everyone or to one student.
class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  final _form = GlobalKey<FormState>();
  final _title = {for (final l in const ['kk', 'ru', 'en']) l: TextEditingController()};
  final _body = {for (final l in const ['kk', 'ru', 'en']) l: TextEditingController()};
  final _target = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [..._title.values, ..._body.values, _target]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final t = context.tr;
    final state = AppScope.read(context);
    setState(() => _busy = true);
    try {
      String? targetId;
      final username = _target.text.trim();
      if (username.isNotEmpty) {
        final users = await state.admin!.users(search: username);
        final match = users.where((u) => (u['username'] as String).toLowerCase() == username.toLowerCase());
        if (match.isEmpty) throw Exception(t('user_not_found'));
        targetId = match.first['id'] as String;
      }
      await state.admin!.sendNotification(
        targetUserId: targetId,
        title: {for (final e in _title.entries) e.key: e.value.text.trim()},
        body: {for (final e in _body.entries) e.key: e.value.text.trim()},
      );
      if (!mounted) return;
      showSnack(context, t('notification_sent'));
      for (final c in [..._title.values, ..._body.values]) {
        c.clear();
      }
    } catch (e) {
      if (mounted) showSnack(context, e is Exception && e is! Error ? e.toString().replaceFirst('Exception: ', '') : t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return AppPage(
      title: t('admin_notifications'),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          TextFormField(
            controller: _target,
            decoration: InputDecoration(labelText: t('recipient_username'), helperText: t('recipient_hint')),
          ),
          for (final l in const ['kk', 'ru', 'en']) ...[
            SectionHeader(t('lang_$l')),
            GlassCard(
              child: Column(children: [
                TextFormField(
                  controller: _title[l],
                  decoration: InputDecoration(labelText: t('title')),
                  validator: (v) => (v == null || v.trim().isEmpty) ? t('err_required') : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _body[l],
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(labelText: t('message')),
                  validator: (v) => (v == null || v.trim().isEmpty) ? t('err_required') : null,
                ),
              ]),
            ),
          ],
          const SizedBox(height: 18),
          GradientButton(label: t('send'), icon: Icons.send, loading: _busy, onPressed: _send),
          const SizedBox(height: 8),
          Text(t('notification_all_langs'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
        ]),
      ),
    );
  }
}
