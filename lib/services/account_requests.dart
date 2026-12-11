import '../logic/exam_engine.dart' show newUuid;
import 'auth_service.dart';
import 'local_db.dart';
import 'password_hasher.dart';

/// Account requests made from the login screen. Students never create accounts themselves:
/// a request waits on this device until an administrator approves or rejects it.
///
/// The chosen password is stored only as a PBKDF2 hash and is removed from the request once an
/// administrator has decided.
class AccountRequests {
  AccountRequests(this.db);

  final LocalDb db;

  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';

  /// Limit on open requests per device, so the list cannot be flooded.
  static const maxPending = 200;

  static String? _clean(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();

  /// Latest request for [username] (case-insensitive), or null.
  Map<String, dynamic>? latestFor(String username) {
    final u = username.trim().toLowerCase();
    for (final r in db.requests.reversed) {
      if ((r['username'] as String).toLowerCase() == u) return r;
    }
    return null;
  }

  Future<Map<String, dynamic>> submit({
    required String username,
    required String password,
    required String fullName,
    String? school,
    String? grade,
    String? contact,
    String? message,
  }) async {
    final name = username.trim();
    if (!usernamePattern.hasMatch(name)) throw const AppError('err_INVALID_USERNAME');
    final pwProblem = passwordProblem(password);
    if (pwProblem != null) throw AppError(pwProblem);
    if (fullName.trim().length < 2) throw const AppError('err_required');
    if (db.accountByUsername(name) != null) throw const AppError('err_USERNAME_TAKEN');
    final last = latestFor(name);
    if (last != null && last['status'] == pending) throw const AppError('err_REQUEST_EXISTS');
    if (db.requests.where((r) => r['status'] == pending).length >= maxPending) {
      throw const AppError('err_TOO_MANY_REQUESTS');
    }
    final request = <String, dynamic>{
      'id': newUuid(),
      'username': name,
      'full_name': fullName.trim(),
      'school': _clean(school),
      'grade': _clean(grade),
      'contact': _clean(contact),
      'message': _clean(message),
      'status': pending,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'password': PasswordHasher.hash(password),
    };
    db.requests.add(request);
    await db.saveRequests();
    await db.logAudit(null, 'request_submitted', target: {'username': name});
    return publicRequest(request);
  }

  /// Request fields that may be shown (never the password hash).
  static Map<String, dynamic> publicRequest(Map<String, dynamic> r) => Map<String, dynamic>.from(r)..remove('password');
}
