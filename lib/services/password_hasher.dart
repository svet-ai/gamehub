import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PBKDF2-HMAC-SHA256 password hashing. Only the salt and the derived key are stored on the
/// device; the password itself is never saved.
class PasswordHasher {
  static const defaultIterations = 60000;
  static const _keyLength = 32;

  static Map<String, dynamic> hash(String password, {int iterations = defaultIterations, List<int>? salt}) {
    final s = salt ?? _randomBytes(16);
    return {
      'algo': 'pbkdf2-sha256',
      'iterations': iterations,
      'salt': base64Encode(s),
      'hash': base64Encode(pbkdf2(utf8.encode(password), s, iterations, _keyLength)),
    };
  }

  static bool verify(String password, Map<String, dynamic>? stored) {
    if (stored == null || stored['algo'] != 'pbkdf2-sha256') return false;
    final salt = base64Decode(stored['salt'] as String);
    final expected = base64Decode(stored['hash'] as String);
    final actual = pbkdf2(utf8.encode(password), salt, (stored['iterations'] as num).toInt(), expected.length);
    return _constantTimeEquals(actual, expected);
  }

  static Uint8List pbkdf2(List<int> password, List<int> salt, int iterations, int length) {
    final hmac = Hmac(sha256, password);
    final out = BytesBuilder();
    for (var block = 1; out.length < length; block++) {
      final u1 = hmac.convert([...salt, (block >> 24) & 0xff, (block >> 16) & 0xff, (block >> 8) & 0xff, block & 0xff]).bytes;
      final t = Uint8List.fromList(u1);
      var u = u1;
      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      out.add(t);
    }
    return Uint8List.fromList(out.takeBytes().sublist(0, length));
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static List<int> _randomBytes(int n) {
    final r = Random.secure();
    return List<int>.generate(n, (_) => r.nextInt(256));
  }
}
