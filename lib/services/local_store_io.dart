import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'local_store.dart';

Future<LocalStore> openPlatformStore() async {
  final base = await getApplicationSupportDirectory();
  return FileStore(Directory('${base.path}/elanplair'));
}

LocalStore fileStoreAt(Object dir) => FileStore(dir is Directory ? dir : Directory(dir.toString()));

/// JSON files in the app's private storage. Writes go to a temporary file first, so a crash never
/// leaves a half-written document.
class FileStore extends LocalStore {
  FileStore(this._dir) {
    if (!_dir.existsSync()) _dir.createSync(recursive: true);
  }

  final Directory _dir;

  File _file(String name) => File('${_dir.path}/${LocalStore.safeName(name)}.json');

  @override
  Future<dynamic> read(String name) async {
    final f = _file(name);
    if (!f.existsSync()) return null;
    try {
      return jsonDecode(await f.readAsString());
    } catch (_) {
      return null; // corrupted cache is ignored and rebuilt
    }
  }

  // Writes to the same document run one after another (the sync and the app may save at once).
  final Map<String, Future<void>> _queue = {};

  Future<void> _serial(String name, Future<void> Function() op) {
    final key = LocalStore.safeName(name);
    final prev = _queue[key] ?? Future<void>.value();
    final next = prev.catchError((_) {}).then((_) => op());
    _queue[key] = next;
    return next.whenComplete(() {
      if (identical(_queue[key], next)) _queue.remove(key);
    });
  }

  @override
  Future<void> writeRaw(String name, Object? value) {
    final data = jsonEncode(value); // encode now, so later changes to [value] are not written
    return _serial(name, () async {
      final f = _file(name);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(data, flush: true);
      await tmp.rename(f.path);
    });
  }

  @override
  Future<void> deleteRaw(String name) => _serial(name, () async {
        final f = _file(name);
        if (f.existsSync()) await f.delete();
      });
}
