import 'package:elanplair_up/services/secure_session_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const key = 'sb-abcd-auth-token';

  test('session persists in secure storage until removed', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final s = SecureSessionStorage(persistSessionKey: key);
    await s.initialize();
    expect(await s.hasAccessToken(), isFalse);
    await s.persistSession('{"access_token":"a","refresh_token":"r"}');
    // A new instance = the app was closed and opened again.
    final reopened = SecureSessionStorage(persistSessionKey: key);
    await reopened.initialize();
    expect(await reopened.hasAccessToken(), isTrue);
    expect(await reopened.accessToken(), contains('refresh_token'));
    await reopened.removePersistedSession(); // only on explicit logout / revocation
    expect(await reopened.hasAccessToken(), isFalse);
  });

  test('migrates a session saved in plain preferences by an older build', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({key: '{"access_token":"old"}'});
    final s = SecureSessionStorage(persistSessionKey: key);
    await s.initialize();
    expect(await s.accessToken(), '{"access_token":"old"}');
    expect((await SharedPreferences.getInstance()).getString(key), isNull);
  });

  test('default key matches supabase_flutter', () {
    expect(SecureSessionStorage.defaultKeyFor('https://abcd.supabase.co'), key);
  });
}
