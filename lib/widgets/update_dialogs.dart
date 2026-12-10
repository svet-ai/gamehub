import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/update_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Checks GitHub Releases for a newer APK. Automatic checks ([manual] = false) stay silent when
/// nothing is found or the network is down; the manual check in Settings always reports a result.
Future<void> checkForUpdates(BuildContext context, {bool manual = false}) async {
  final t = context.tr;
  final state = AppScope.read(context);
  if (!UpdateService.supported) {
    if (manual) showSnack(context, t('update_android_only'));
    return;
  }
  UpdateCheck? result;
  try {
    result = await state.updates.check();
  } catch (e) {
    if (manual && context.mounted) showSnack(context, t.error(e), error: true);
    return;
  }
  if (!context.mounted) return;
  if (result == null || !result.available) {
    if (manual) showSnack(context, t('update_latest', {'v': result?.currentName ?? ''}));
    return;
  }
  await showUpdateDialog(context, result);
}

Future<void> showUpdateDialog(BuildContext context, UpdateCheck check) async {
  final t = context.tr;
  final lang = AppScope.read(context).lang;
  final required = check.required;
  await showDialog<void>(
    context: context,
    barrierDismissible: !required,
    builder: (ctx) => PopScope(
      canPop: !required,
      child: AlertDialog(
        title: Row(children: [
          const Icon(Icons.system_update, color: AppColors.cyan),
          const SizedBox(width: 10),
          Expanded(child: Text(t('update_available'))),
        ]),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('update_versions', {'from': check.currentName, 'to': check.info.versionName}),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            if (required) ...[
              const SizedBox(height: 8),
              Text(t('update_required'), style: const TextStyle(color: AppColors.gold)),
            ],
            if (check.info.notesFor(lang).trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(t('update_notes'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
              const SizedBox(height: 4),
              Text(check.info.notesFor(lang)),
            ],
            const SizedBox(height: 12),
            Text(t('update_data_safe'), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
          ]),
        ),
        actions: [
          if (!required) TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('update_later'))),
          FilledButton.icon(
            icon: const Icon(Icons.download),
            label: Text(t('update_now')),
            onPressed: () async {
              final done = await _downloadAndInstall(ctx, check.info);
              if (done && !required && ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    ),
  );
}

/// Returns true once Android's installer has been opened.
Future<bool> _downloadAndInstall(BuildContext context, UpdateInfo info) async {
  final t = context.tr;
  final updates = AppScope.read(context).updates;
  try {
    if (!await updates.canInstall()) {
      if (!context.mounted) return false;
      final go = await confirm(context, t('update_permission'), confirmLabel: t('open_settings'));
      if (go) await updates.openInstallSettings();
      return false; // the user taps Update Now again after allowing it
    }
  } catch (e) {
    if (context.mounted) showSnack(context, t.error(e), error: true);
    return false;
  }
  if (!context.mounted) return false;
  final progress = ValueNotifier<double?>(null);
  final nav = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (_, v, _) => Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t('update_downloading')),
            const SizedBox(height: 14),
            LinearProgressIndicator(value: v),
            const SizedBox(height: 8),
            Text(v == null ? '' : '${(v * 100).round()}%', style: const TextStyle(color: AppColors.textDim)),
          ]),
        ),
      ),
    ),
  );
  try {
    final file = await updates.download(info, onProgress: (r, total) {
      progress.value = total > 0 ? r / total : null;
    });
    nav.pop();
    await updates.install(file);
    return true;
  } catch (e) {
    nav.pop();
    if (context.mounted) showSnack(context, t.error(e), error: true);
    return false;
  } finally {
    progress.dispose();
  }
}
