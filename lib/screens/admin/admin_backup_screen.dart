import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Export and import of accounts and learning data as a JSON file, for moving students to
/// another device or keeping a backup. Passwords are exported only as PBKDF2 hashes.
class AdminBackupScreen extends StatefulWidget {
  const AdminBackupScreen({super.key});

  @override
  State<AdminBackupScreen> createState() => _AdminBackupScreenState();
}

class _AdminBackupScreenState extends State<AdminBackupScreen> {
  bool _learning = true;
  bool _busy = false;
  String? _report;

  Future<void> _export() async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    setState(() => _busy = true);
    try {
      final data = await admin.exportData(includeLearning: _learning);
      final now = DateTime.now();
      final name =
          'elanplair_backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.json';
      final uri = await FilePicker.saveFile(
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(jsonEncode(data))),
        mimeType: 'application/json',
      );
      if (mounted && uri != null) showSnack(context, t('backup_exported', {'n': (data['accounts'] as List).length}));
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Online version: uploads the accounts and results that this device has from the offline
  /// version (password hashes only), so those students can sign in everywhere.
  Future<void> _uploadOffline() async {
    final t = context.tr;
    final state = AppScope.read(context);
    if (!await confirm(context, t('offline_upload_confirm', {'n': state.offlineAccountsToUpload}))) return;
    setState(() => _busy = true);
    try {
      final r = await state.uploadOfflineData();
      if (mounted) {
        setState(
          () => _report = t('backup_import_report', {
            'added': r['added'],
            'merged': r['merged'],
            'skipped': (r['skipped'] as List).length,
          }),
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final t = context.tr;
    final admin = AppScope.read(context).admin!;
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['json']);
    if (files.isEmpty || !mounted) return;
    if (!await confirm(context, t('backup_import_confirm'))) return;
    setState(() => _busy = true);
    try {
      final raw = jsonDecode(utf8.decode(await files.first.readAsBytes()));
      if (raw is! Map) throw const FormatException();
      final r = await admin.importData(Map<String, dynamic>.from(raw));
      if (mounted) {
        setState(
          () => _report = t('backup_import_report', {
            'added': r['added'],
            'merged': r['merged'],
            'skipped': (r['skipped'] as List).length,
          }),
        );
      }
    } on FormatException {
      if (mounted) showSnack(context, t('err_BACKUP_FORMAT'), error: true);
    } catch (e) {
      if (mounted) showSnack(context, t.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final state = AppScope.of(context);
    final toUpload = state.offlineAccountsToUpload;
    return AppPage(
      title: t('admin_backup'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (toUpload > 0) ...[
            GlassCard(
              borderColor: AppColors.cyan.withValues(alpha: 0.7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(t('offline_upload_title'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text(t('offline_upload_hint', {'n': toUpload}), style: const TextStyle(color: AppColors.textDim)),
                  const SizedBox(height: 12),
                  GradientButton(
                    key: const ValueKey('offline_upload'),
                    label: t('offline_upload_button'),
                    icon: Icons.cloud_upload_outlined,
                    loading: _busy,
                    onPressed: _uploadOffline,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('backup_export_title'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 6),
                Text(t(state.online ? 'backup_export_hint_online' : 'backup_export_hint'),
                    style: const TextStyle(color: AppColors.textDim)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _learning,
                  onChanged: (v) => setState(() => _learning = v),
                  title: Text(t('backup_include_learning')),
                ),
                GradientButton(label: t('export'), icon: Icons.upload_file, loading: _busy, onPressed: _export),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('backup_import_title'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 6),
                Text(t('backup_import_hint'), style: const TextStyle(color: AppColors.textDim)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _import,
                  icon: const Icon(Icons.download),
                  label: Text(t('import')),
                ),
                if (_report != null) ...[
                  const SizedBox(height: 10),
                  Text(_report!, style: const TextStyle(color: AppColors.success)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            borderColor: AppColors.warning.withValues(alpha: 0.6),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(child: Text(t('backup_security_note'), style: const TextStyle(fontSize: 13))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
