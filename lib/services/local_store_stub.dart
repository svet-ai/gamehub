import 'local_store.dart';

Future<LocalStore> openPlatformStore() async => MemoryStore();

LocalStore fileStoreAt(Object dir) => throw UnsupportedError('File storage is not available here');
