import 'dart:async';

import 'local_store_stub.dart'
    if (dart.library.io) 'local_store_io.dart'
    if (dart.library.js_interop) 'local_store_web.dart'
    as platform;

/// Small JSON document store for the app's data (question cache, attempts, bookmarks, profile).
/// On Android and iOS the documents are files in the app's private storage; on the website they
/// are kept in the browser's storage. Listeners are told about every write (used by the sync).
abstract class LocalStore {
  LocalStore();

  /// The store for this platform.
  static Future<LocalStore> open() => platform.openPlatformStore();

  /// A file store in [dir] (tests and tools; not available on the web).
  factory LocalStore.at(Object dir) => platform.fileStoreAt(dir);

  /// A store that keeps everything in memory (the admin mirror of the online database, tests).
  factory LocalStore.memory() = MemoryStore;

  final _writes = StreamController<String>.broadcast(sync: true);

  /// Names of documents written or deleted through this store.
  Stream<String> get writes => _writes.stream;

  Future<dynamic> read(String name);

  Future<void> write(String name, Object? value) async {
    await writeRaw(name, value);
    _writes.add(name);
  }

  Future<void> delete(String name) async {
    await deleteRaw(name);
    _writes.add(name);
  }

  /// Writes without telling listeners (data that came from the server).
  Future<void> writeRaw(String name, Object? value);

  Future<void> deleteRaw(String name);

  static String safeName(String name) => name.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
}

class MemoryStore extends LocalStore {
  final Map<String, Object?> _data = {};

  @override
  Future<dynamic> read(String name) async => _data[LocalStore.safeName(name)];

  @override
  Future<void> writeRaw(String name, Object? value) async => _data[LocalStore.safeName(name)] = value;

  @override
  Future<void> deleteRaw(String name) async => _data.remove(LocalStore.safeName(name));
}
