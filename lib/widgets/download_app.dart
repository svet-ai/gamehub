import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';

/// Website only: link to the latest Android APK, published on the site by every release.
class DownloadAppButton extends StatelessWidget {
  const DownloadAppButton({super.key, this.compact = false});
  final bool compact;

  /// `download/elanplair-up.apk` on this website (the deploy workflow keeps it current).
  static Uri? get apkUrl =>
      kIsWeb ? Uri.base.resolve('download/elanplair-up.apk') : ApiConfig.site()?.resolve('download/elanplair-up.apk');

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();
    final t = context.tr;
    final url = apkUrl!;
    Future<void> open() => launchUrl(url, webOnlyWindowName: '_self');
    if (compact) {
      return ListTile(
        key: const ValueKey('download_apk'),
        leading: const Icon(Icons.android, color: AppColors.success),
        title: Text(t('download_android_app')),
        subtitle: Text(t('download_android_hint'), style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.download),
        onTap: open,
      );
    }
    return OutlinedButton.icon(
      key: const ValueKey('download_apk'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.success,
        side: const BorderSide(color: AppColors.success),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: open,
      icon: const Icon(Icons.android),
      label: Text(t('download_android_app')),
    );
  }
}
