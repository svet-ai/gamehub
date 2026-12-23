import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'auth_service.dart' show AppError;

/// Contents of `version.json`, published with every GitHub Release by the build workflow.
class UpdateInfo {
  final String versionName;
  final int versionCode;
  final Uri apkUrl;
  final Map<String, String> releaseNotes; // per language; 'default' when not translated
  final int minSupportedVersionCode;
  final bool mandatory;
  final String sha256;

  const UpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.releaseNotes,
    required this.minSupportedVersionCode,
    required this.mandatory,
    required this.sha256,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> j) {
    final url = Uri.parse(j['apk_url'] as String);
    if (url.scheme != 'https') throw const FormatException('apk_url must use https');
    final sha = (j['sha256'] as String).trim().toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) throw const FormatException('invalid sha256');
    final notes = j['release_notes'];
    return UpdateInfo(
      versionName: j['version_name'] as String,
      versionCode: (j['version_code'] as num).toInt(),
      apkUrl: url,
      releaseNotes: notes is Map
          ? notes.map((k, v) => MapEntry(k.toString(), v.toString()))
          : {'default': (notes ?? '').toString()},
      minSupportedVersionCode: (j['min_supported_version_code'] as num?)?.toInt() ?? 0,
      mandatory: j['mandatory'] == true,
      sha256: sha,
    );
  }

  String notesFor(String lang) => releaseNotes[lang] ?? releaseNotes['default'] ?? releaseNotes['en'] ?? '';

  /// A new version is available for an app running [currentCode].
  bool isNewerThan(int currentCode) => versionCode > currentCode;

  /// The user cannot postpone this update.
  bool isRequiredFor(int currentCode) => mandatory || currentCode < minSupportedVersionCode;
}

class UpdateCheck {
  final UpdateInfo info;
  final int currentCode;
  final String currentName;
  const UpdateCheck(this.info, this.currentCode, this.currentName);
  bool get available => info.isNewerThan(currentCode);
  bool get required => available && info.isRequiredFor(currentCode);
}

/// Android in-app updates from GitHub Releases: check `version.json`, download the APK with
/// progress, verify its SHA-256 and hand it to Android's package installer, which asks the user to
/// confirm. Android itself refuses an APK signed with a different key, so updates keep the same
/// application id and signing key, and all app data is preserved.
class UpdateService {
  UpdateService({String? manifestUrl, HttpClient Function()? httpClient})
      : manifestUrl = Uri.parse(manifestUrl ?? defaultManifestUrl),
        _http = httpClient ?? HttpClient.new;

  static const defaultManifestUrl = String.fromEnvironment(
    'UPDATE_MANIFEST_URL',
    defaultValue: 'https://github.com/svet-ai/gamehub/releases/latest/download/version.json',
  );
  static const _channel = MethodChannel('kz.elanplair/updater');

  final Uri manifestUrl;
  final HttpClient Function() _http;

  static bool get supported => !kIsWeb && Platform.isAndroid;

  Future<UpdateCheck?> check() async {
    if (!supported) return null;
    final pkg = await PackageInfo.fromPlatform();
    final current = int.tryParse(pkg.buildNumber) ?? 0;
    final client = _http()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(manifestUrl);
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode == 404) return null; // no release published yet
      if (res.statusCode != 200) throw AppError('err_update_check', 'HTTP ${res.statusCode}');
      final body = await res.transform(utf8.decoder).join();
      final info = UpdateInfo.fromJson(jsonDecodeMap(body));
      return UpdateCheck(info, current, pkg.version);
    } on AppError {
      rethrow;
    } on FormatException catch (e) {
      throw AppError('err_update_check', e.message);
    } catch (e) {
      throw AppError('err_network', e.toString());
    } finally {
      client.close();
    }
  }

  /// Downloads the APK into the app's private cache and verifies the checksum.
  /// [onProgress] receives (received bytes, total bytes or -1).
  Future<File> download(UpdateInfo info, {void Function(int received, int total)? onProgress}) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    if (dir.existsSync()) dir.deleteSync(recursive: true); // old or partial downloads
    dir.createSync(recursive: true);
    final file = File('${dir.path}/elanplair-up-${info.versionCode}.apk');
    final client = _http()..connectionTimeout = const Duration(seconds: 20);
    IOSink? sink;
    try {
      final req = await client.getUrl(info.apkUrl);
      final res = await req.close();
      if (res.statusCode != 200) throw AppError('err_update_download', 'HTTP ${res.statusCode}');
      final total = res.contentLength;
      var received = 0;
      final digestSink = _DigestSink();
      final hasher = sha256.startChunkedConversion(digestSink);
      sink = file.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      hasher.close();
      if (digestSink.value.toString() != info.sha256) {
        file.deleteSync();
        throw const AppError('err_update_checksum');
      }
      return file;
    } on AppError {
      rethrow;
    } catch (e) {
      await sink?.close();
      if (file.existsSync()) file.deleteSync();
      throw AppError('err_update_download', e.toString());
    } finally {
      client.close();
    }
  }

  /// Whether Android lets this app open the package installer ("Install unknown apps").
  Future<bool> canInstall() async => await _channel.invokeMethod<bool>('canInstall') ?? false;

  Future<void> openInstallSettings() => _channel.invokeMethod('openInstallSettings');

  /// Opens Android's package installer; the user confirms the update there.
  Future<void> install(File apk) async {
    try {
      await _channel.invokeMethod('install', {'path': apk.path});
    } on PlatformException catch (e) {
      throw AppError('err_update_install', e.message);
    }
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

/// Verifies a downloaded file against an expected SHA-256 (hex). Used by tests and tooling.
Future<bool> verifySha256(File file, String expectedHex) async {
  final digest = await sha256.bind(file.openRead()).first;
  return digest.toString() == expectedHex.toLowerCase();
}

Map<String, dynamic> jsonDecodeMap(String body) {
  final v = jsonDecode(body);
  if (v is! Map) throw const FormatException('version.json must be an object');
  return Map<String, dynamic>.from(v);
}
