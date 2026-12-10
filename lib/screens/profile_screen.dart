import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../services/update_service.dart';
import '../widgets/common.dart';
import '../widgets/update_dialogs.dart';
import 'admin/admin_home_screen.dart';
import 'auth/change_password_screen.dart';
import 'auth/login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final p = state.profile!;
    final progress = state.progress;
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
        Text(t('profile'), style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 14),
        GlassCard(
          child: Row(children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.purple,
              child: Text(p.displayName.characters.first.toUpperCase(), style: const TextStyle(fontSize: 28, color: Colors.white)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.displayName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text('@${p.username}', style: const TextStyle(color: AppColors.textDim)),
                const SizedBox(height: 4),
                Text(p.isAdmin ? t('role_admin') : t('role_student'), style: const TextStyle(color: AppColors.cyan)),
                if (p.school != null || p.grade != null)
                  Text([p.school, p.grade].whereType<String>().join(' · '), style: const TextStyle(color: AppColors.textDim)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        if (progress != null)
          StatGrid(children: [
            StatTile(label: t('tests_completed'), value: '${progress.testsCompleted}', icon: Icons.assignment_turned_in_outlined),
            StatTile(label: t('best_score'), value: '${progress.bestSimulation ?? '—'}', icon: Icons.emoji_events_outlined, color: AppColors.gold),
          ]),
        SectionHeader(t('settings')),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(t('language')),
              trailing: const LanguageSwitcher(),
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: Text(t('change_password')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
            ),
            ListTile(
              leading: state.syncing
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync),
              title: Text(t('sync_now')),
              subtitle: Text(t('sync_hint'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              onTap: state.syncing
                  ? null
                  : () async {
                      await state.syncAll(forceBank: true);
                      if (context.mounted) showSnack(context, t('synced'));
                    },
            ),
            if (UpdateService.supported)
              ListTile(
                leading: const Icon(Icons.system_update),
                title: Text(t('check_updates')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => checkForUpdates(context, manual: true),
              ),
            if (p.isAdmin)
              ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: AppColors.gold),
                title: Text(t('admin_panel')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminHomeScreen())),
              ),
          ]),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
          onPressed: () async {
            if (await confirm(context, t('logout_confirm'), confirmLabel: t('logout'), danger: true)) {
              await state.logout();
            }
          },
          icon: const Icon(Icons.logout),
          label: Text(t('logout')),
        ),
        const SizedBox(height: 16),
        Center(child: Text('ELANPLAIR-UP · ${t('tagline')}', style: const TextStyle(color: AppColors.textDim, fontSize: 12))),
      ]),
    );
  }
}
