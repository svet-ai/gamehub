import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'local_store.dart';

Future<LocalStore> openPlatformStore() async => WebStore(await SharedPreferences.getInstance());

LocalStore fileStoreAt(Object dir) => throw UnsupportedError('File storage is not available on the web');

/// Browser storage for the website. Large documents that do not fit are kept in memory for the
/// session only; the online database stays the source of truth.
class WebStore extends LocalStore {
  WebStore(this._prefs);

  final SharedPreferences _prefs;
  final Map<String, Object?> _memory = {};
  static const _prefix = 'elan_doc_';
  static const _maxBytes = 1500000;

  @override
  Future<dynamic> read(String name) async {
    final key = LocalStore.safeName(name);
    if (_memory.containsKey(key)) return _memory[key];
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeRaw(String name, Object? value) async {
    final key = LocalStore.safeName(name);
    final raw = jsonEncode(value);
    if (raw.length > _maxBytes) {
      _memory[key] = jsonDecode(raw);
      await _prefs.remove('$_prefix$key');
      return;
    }
    _memory.remove(key);
    try {
      await _prefs.setString('$_prefix$key', raw);
    } catch (_) {
      _memory[key] = jsonDecode(raw); // browser storage full
    }
  }

  @override
  Future<void> deleteRaw(String name) async {
    final key = LocalStore.safeName(name);
    _memory.remove(key);
    await _prefs.remove('$_prefix$key');
  }
}
