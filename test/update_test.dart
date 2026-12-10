import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:elanplair_up/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> manifest({int code = 1002003, int min = 0, bool mandatory = false, String? sha, String url = 'https://github.com/o/r/releases/download/v1.2.3/a.apk'}) => {
      'version_name': '1.2.3',
      'version_code': code,
      'apk_url': url,
      'release_notes': {'kk': 'Жаңа', 'ru': 'Новое', 'default': 'New'},
      'min_supported_version_code': min,
      'mandatory': mandatory,
      'sha256': sha ?? sha256.convert(utf8.encode('apk')).toString(),
    };

void main() {
  test('parses version.json and compares versions', () {
    final info = UpdateInfo.fromJson(manifest());
    expect(info.isNewerThan(1), isTrue);
    expect(info.isNewerThan(1002003), isFalse);
    expect(info.isRequiredFor(1), isFalse);
    expect(info.notesFor('ru'), 'Новое');
    expect(info.notesFor('en'), 'New');
  });

  test('minimum supported version or mandatory flag forces the update', () {
    expect(UpdateInfo.fromJson(manifest(min: 5)).isRequiredFor(4), isTrue);
    expect(UpdateInfo.fromJson(manifest(min: 5)).isRequiredFor(5), isFalse);
    expect(UpdateInfo.fromJson(manifest(mandatory: true)).isRequiredFor(1000000), isTrue);
    final check = UpdateCheck(UpdateInfo.fromJson(manifest(mandatory: true)), 1002003, '1.2.3');
    expect(check.available, isFalse);
    expect(check.required, isFalse, reason: 'nothing to install when already up to date');
  });

  test('rejects insecure or malformed manifests', () {
    expect(() => UpdateInfo.fromJson(manifest(url: 'http://example.com/a.apk')), throwsFormatException);
    expect(() => UpdateInfo.fromJson(manifest(sha: 'abc')), throwsFormatException);
  });

  test('SHA-256 verification', () async {
    final dir = await Directory.systemTemp.createTemp('upd');
    final f = File('${dir.path}/a.apk')..writeAsStringSync('apk');
    expect(await verifySha256(f, sha256.convert(utf8.encode('apk')).toString()), isTrue);
    expect(await verifySha256(f, sha256.convert(utf8.encode('tampered')).toString()), isFalse);
  });

  test('version.json produced by the release workflow is accepted by the app', () async {
    final sha = sha256.convert(utf8.encode('apk')).toString();
    final res = await Process.run('python3', ['tools/make_version_json.py'], environment: {
      'TAG': 'v1.2.3',
      'REPO': 'svet-ai/gamehub',
      'APK': 'elanplair-up-1.2.3.apk',
      'SHA': sha,
      'VERSION_NAME': '1.2.3',
      'VERSION_CODE': '1002003',
      'NOTES': 'Fixes\n[ru]\nИсправления\n',
      'MIN_SUPPORTED_VERSION_CODE': '7',
    });
    expect(res.exitCode, 0, reason: '${res.stderr}');
    final info = UpdateInfo.fromJson(jsonDecode(res.stdout as String) as Map<String, dynamic>);
    expect(info.versionCode, 1002003);
    expect(info.sha256, sha);
    expect(info.minSupportedVersionCode, 7);
    expect(info.notesFor('ru'), 'Исправления');
    expect(info.notesFor('kk'), 'Fixes');
  });
}
