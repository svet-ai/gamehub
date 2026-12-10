import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Small JSON file store for offline data (question cache, attempts, bookmarks, profile).
class LocalStore {
  LocalStore._(this._dir);

  final Directory _dir;

  static Future<LocalStore> open() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/elanplair');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return LocalStore._(dir);
  }

  /// For tests.
  factory LocalStore.at(Directory dir) {
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return LocalStore._(dir);
  }

  File _file(String name) => File('${_dir.path}/${name.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_')}.json');

  Future<dynamic> read(String name) async {
    final f = _file(name);
    if (!f.existsSync()) return null;
    try {
      return jsonDecode(await f.readAsString());
    } catch (_) {
      return null; // corrupted cache is ignored and rebuilt
    }
  }

  Future<void> write(String name, Object? value) async {
    final f = _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(value), flush: true);
    await tmp.rename(f.path);
  }

  Future<void> delete(String name) async {
    final f = _file(name);
    if (f.existsSync()) await f.delete();
  }
}
