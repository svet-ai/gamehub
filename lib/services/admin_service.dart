import '../logic/exam_engine.dart';
import '../logic/question_io.dart';
import '../models/models.dart';
import 'account_requests.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'content_repository.dart';
import 'local_db.dart';
import 'local_store.dart';
import 'password_hasher.dart';
import 'progress_repository.dart';

/// Administrator operations. Every method re-checks that the signed-in account is an active
/// administrator who has changed the temporary password, so hiding the admin screens is never the
/// only protection.
///
/// Online ([api] set), changes are made by the server, which checks the administrator role again,
/// and [db]/[store] are an in-memory copy of the shared database ([refresh] downloads it, only
/// what changed), so the statistics below work the same way for both versions.
class AdminService {
  AdminService({
    required this.db,
    required this.store,
    required this.content,
    required this.currentUserId,
    this.api,
    this.onQuestionsChanged,
  });

  final LocalDb db;
  final LocalStore store;
  final ContentRepository content;
  final String Function() currentUserId;
  final ApiClient? api;

  /// Online: downloads question changes to this device after an administrator edit.
  final Future<void> Function()? onQuestionsChanged;

  bool get online => api != null;
  DateTime? _refreshedAt;
  final Map<String, int> _docRevisions = {};

  /// Online: downloads accounts, logs, requests and learning data from the shared database
  /// (learning data only when it changed). Calls within a few seconds reuse the last copy.
  Future<void> refresh({bool force = false}) async {
    if (!online) return;
    if (!force && _refreshedAt != null && DateTime.now().difference(_refreshedAt!) < const Duration(seconds: 10)) return;
    final res = await api!.post('admin/snapshot', {'known': _docRevisions}, const Duration(seconds: 90));
    List<Map<String, dynamic>> list(Object? v) =>
        v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];
    db.accounts = list(res['accounts']);
    db.sessions = list(res['sessions']);
    db.authEvents = list(res['auth_events']);
    db.audit = list(res['audit']);
    db.requests = list(res['requests']);
    db.notifications = list(res['notifications']);
    final revisions = Map<String, dynamic>.from((res['revisions'] as Map?) ?? const {});
    final docs = Map<String, dynamic>.from((res['docs'] as Map?) ?? const {});
    for (final e in docs.entries) {
      final parts = e.key.split('|');
      if (parts.length != 2 || e.value is! Map) continue;
      final doc = e.value as Map;
      await store.writeRaw('${parts[1]}_${parts[0]}', doc['data']);
      _docRevisions[e.key] = (doc['revision'] as num).toInt();
    }
    for (final k in _docRevisions.keys.where((k) => !revisions.containsKey(k)).toList()) {
      final parts = k.split('|');
      await store.deleteRaw('${parts[1]}_${parts[0]}');
      _docRevisions.remove(k);
    }
    _refreshedAt = DateTime.now();
  }

  Future<Map<String, dynamic>> _call(String route, Map<String, dynamic> body) async {
    final res = await api!.post(route, body);
    _refreshedAt = null;
    await refresh();
    return res;
  }

  Map<String, dynamic> _requireAdmin() {
    if (online) return db.accountById(currentUserId()) ?? {'id': currentUserId()}; // the server checks
    final me = db.accountById(currentUserId());
    if (me == null || me['role'] != 'admin' || me['status'] != 'active') throw const AppError('err_ADMIN_ONLY');
    if (me['must_change_password'] == true) throw const AppError('err_PASSWORD_CHANGE_REQUIRED');
    return me;
  }

  Map<String, dynamic> _target(String userId) {
    final a = db.accountById(userId);
    if (a == null) throw const AppError('err_USER_NOT_FOUND');
    return a;
  }

  int get _activeAdmins => db.accounts.where((a) => a['role'] == 'admin' && a['status'] == 'active').length;

  void _checkPassword(String pw) {
    final p = passwordProblem(pw);
    if (p != null) throw AppError(p);
  }

  // ---------------- accounts ----------------

  Future<Map<String, dynamic>> createUser({
    required String username,
    required String password,
    String? fullName,
    String? school,
    String? grade,
    String role = 'student',
    Map<String, bool>? permissions,
  }) async {
    final me = _requireAdmin();
    if (online) {
      final r = await _call('admin/user_create', {
        'username': username.trim(),
        'password': password,
        'full_name': _clean(fullName),
        'school': _clean(school),
        'grade': _clean(grade),
        'role': role,
        'permissions': permissions ?? <String, bool>{},
      });
      return {'id': r['id'], 'username': r['username']};
    }
    final name = username.trim();
    if (!usernamePattern.hasMatch(name)) throw const AppError('err_INVALID_USERNAME');
    if (db.accountByUsername(name) != null) throw const AppError('err_USERNAME_TAKEN');
    _checkPassword(password);
    final account = <String, dynamic>{
      'id': newUuid(),
      'username': name,
      'full_name': _clean(fullName),
      'school': _clean(school),
      'grade': _clean(grade),
      'role': role == 'admin' ? 'admin' : 'student',
      'status': 'active',
      'must_change_password': true,
      'permissions': permissions ?? <String, bool>{},
      'preferred_lang': 'kk',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'created_by': me['id'],
      'login_count': 0,
      'total_seconds': 0,
      'password': PasswordHasher.hash(password),
    };
    db.accounts.add(account);
    await db.saveAccounts();
    await db.logAudit(me, 'account_created', target: account, details: {'role': account['role']});
    return {'id': account['id'], 'username': name};
  }

  String? _clean(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();

  Future<void> updateUser(String userId, {String? username, String? fullName, String? school, String? grade}) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/user_update', {
        'user_id': userId,
        'username': username?.trim(),
        'full_name': _clean(fullName),
        'school': _clean(school),
        'grade': _clean(grade),
      });
      return;
    }
    final a = _target(userId);
    if (username != null && username.trim() != a['username']) {
      final name = username.trim();
      if (!usernamePattern.hasMatch(name)) throw const AppError('err_INVALID_USERNAME');
      final other = db.accountByUsername(name);
      if (other != null && other['id'] != userId) throw const AppError('err_USERNAME_TAKEN');
      a['username'] = name;
    }
    a['full_name'] = _clean(fullName);
    a['school'] = _clean(school);
    a['grade'] = _clean(grade);
    await db.saveAccounts();
    await db.logAudit(me, 'account_updated', target: a);
  }

  Future<void> resetPassword(String userId, String password) async {
    final me = _requireAdmin();
    if (online) {
      _checkPassword(password);
      await _call('admin/password_reset', {'user_id': userId, 'password': password});
      return;
    }
    final a = _target(userId);
    _checkPassword(password);
    a['password'] = PasswordHasher.hash(password);
    a['must_change_password'] = true;
    await db.saveAccounts();
    await db.logAudit(me, 'password_reset', target: a);
  }

  Future<void> setBlocked(String userId, bool blocked) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/user_block', {'user_id': userId, 'blocked': blocked});
      return;
    }
    final a = _target(userId);
    if (blocked && a['id'] == me['id']) throw const AppError('err_CANNOT_BLOCK_SELF');
    if (blocked && a['role'] == 'admin' && _activeAdmins <= 1) throw const AppError('err_LAST_ADMIN');
    a['status'] = blocked ? 'blocked' : 'active';
    await db.saveAccounts();
    if (blocked) {
      final now = DateTime.now().toUtc().toIso8601String();
      for (final s in db.sessions) {
        if (s['user_id'] == userId && s['ended_at'] == null) {
          s['ended_at'] = now;
          s['end_reason'] = 'blocked';
        }
      }
      await db.saveSessions();
    }
    await db.logAudit(me, blocked ? 'account_blocked' : 'account_unblocked', target: a);
  }

  /// Deletes the account. Its learning data files are removed too.
  Future<void> deleteUser(String userId) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/user_delete', {'user_id': userId});
      return;
    }
    final a = _target(userId);
    if (a['id'] == me['id']) throw const AppError('err_CANNOT_DELETE_SELF');
    if (a['role'] == 'admin' && _activeAdmins <= 1 && a['status'] == 'active') throw const AppError('err_LAST_ADMIN');
    db.accounts.removeWhere((x) => x['id'] == userId);
    await db.saveAccounts();
    for (final key in learningKeys(userId)) {
      await store.delete(key);
    }
    await db.logAudit(me, 'account_deleted', target: a);
  }

  Future<void> setPermissions(String userId, Map<String, bool> permissions) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/permissions', {'user_id': userId, 'permissions': permissions});
      return;
    }
    final a = _target(userId);
    a['permissions'] = permissions;
    await db.saveAccounts();
    await db.logAudit(me, 'permissions_changed', target: a, details: permissions);
  }

  Future<void> setRole(String userId, String role) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/role', {'user_id': userId, 'role': role});
      return;
    }
    final a = _target(userId);
    if (a['id'] == me['id']) throw const AppError('err_CANNOT_CHANGE_OWN_ROLE');
    if (a['role'] == 'admin' && role != 'admin' && _activeAdmins <= 1) throw const AppError('err_LAST_ADMIN');
    a['role'] = role == 'admin' ? 'admin' : 'student';
    await db.saveAccounts();
    await db.logAudit(me, 'role_changed', target: a, details: {'role': a['role']});
  }

  /// Sets the student's UNT preparation level (beginner, intermediate, advanced) and target score.
  Future<void> setUntLevel(String userId, {String? level, int? targetScore}) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/unt_level', {'user_id': userId, 'level': level, 'target_score': targetScore});
      return;
    }
    final a = _target(userId);
    if (level != null && !untLevels.contains(level)) throw const AppError('err_VALIDATION');
    if (targetScore != null && (targetScore < 0 || targetScore > 140)) throw const AppError('err_VALIDATION');
    a['unt_level'] = level;
    a['target_score'] = targetScore;
    await db.saveAccounts();
    await db.logAudit(me, 'unt_level_changed', target: a, details: {'level': level, 'target_score': targetScore});
  }

  static const untLevels = ['beginner', 'intermediate', 'advanced'];

  // ---------------- account requests ----------------

  List<Map<String, dynamic>> requests({String? status}) {
    _requireAdmin();
    return [
      for (final r in db.requests.reversed)
        if (status == null || status.isEmpty || r['status'] == status) AccountRequests.publicRequest(r),
    ];
  }

  int get pendingRequests => db.requests.where((r) => r['status'] == AccountRequests.pending).length;

  Map<String, dynamic> _pendingRequest(String requestId) {
    for (final r in db.requests) {
      if (r['id'] == requestId) {
        if (r['status'] != AccountRequests.pending) throw const AppError('err_REQUEST_DECIDED');
        return r;
      }
    }
    throw const AppError('err_REQUEST_NOT_FOUND');
  }

  /// Approves a pending request and creates the student account with the password the student
  /// chose when requesting it (stored only as a hash). Returns the new account id.
  Future<String> approveRequest(String requestId, {String? untLevel}) async {
    final me = _requireAdmin();
    if (online) {
      final r = await _call('admin/request_approve', {'request_id': requestId, 'unt_level': untLevel});
      return r['account_id'] as String;
    }
    final r = _pendingRequest(requestId);
    final name = r['username'] as String;
    if (db.accountByUsername(name) != null) throw const AppError('err_USERNAME_TAKEN');
    final hash = r['password'];
    if (hash is! Map) throw const AppError('err_REQUEST_NOT_FOUND');
    final now = DateTime.now().toUtc().toIso8601String();
    final account = <String, dynamic>{
      'id': newUuid(),
      'username': name,
      'full_name': r['full_name'],
      'school': r['school'],
      'grade': r['grade'],
      'role': 'student',
      'status': 'active',
      'must_change_password': false,
      'permissions': <String, bool>{},
      'preferred_lang': 'kk',
      'created_at': now,
      'created_by': me['id'],
      'request_id': r['id'],
      'unt_level': untLevel != null && untLevels.contains(untLevel) ? untLevel : null,
      'login_count': 0,
      'total_seconds': 0,
      'password': Map<String, dynamic>.from(hash),
    };
    db.accounts.add(account);
    await db.saveAccounts();
    r
      ..['status'] = AccountRequests.approved
      ..['decided_at'] = now
      ..['decided_by'] = me['username']
      ..['account_id'] = account['id']
      ..remove('password');
    await db.saveRequests();
    await db.logAudit(me, 'request_approved', target: account);
    return account['id'] as String;
  }

  Future<void> rejectRequest(String requestId, {String? reason}) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/request_reject', {'request_id': requestId, 'reason': _clean(reason)});
      return;
    }
    final r = _pendingRequest(requestId);
    r
      ..['status'] = AccountRequests.rejected
      ..['decided_at'] = DateTime.now().toUtc().toIso8601String()
      ..['decided_by'] = me['username']
      ..['reason'] = _clean(reason)
      ..remove('password');
    await db.saveRequests();
    await db.logAudit(me, 'request_rejected', target: {'username': r['username']}, details: {'reason': _clean(reason)});
  }

  // ---------------- backup: accounts and learning data ----------------

  /// Store keys that hold one account's learning data.
  static List<String> learningKeys(String userId) => [
        'attempts_$userId',
        'bookmarks_$userId',
        'mistakes_$userId',
        'question_history_$userId',
        'study_$userId',
      ];

  static const backupFormat = 'elanplair-up-backup';

  /// Exports accounts (with password hashes, never plaintext) and their learning data. When
  /// [userIds] is given, only those accounts are included.
  Future<Map<String, dynamic>> exportData({Set<String>? userIds, bool includeLearning = true}) async {
    await refresh();
    final me = _requireAdmin();
    final accounts = [
      for (final a in db.accounts)
        if (userIds == null || userIds.contains(a['id'])) Map<String, dynamic>.from(a),
    ];
    final learning = <String, dynamic>{};
    if (includeLearning) {
      for (final a in accounts) {
        final id = a['id'] as String;
        final data = <String, dynamic>{};
        for (final key in learningKeys(id)) {
          final v = await store.read(key);
          if (v != null) data[key.substring(0, key.length - id.length - 1)] = v;
        }
        learning[id] = data;
      }
    }
    await db.logAudit(me, 'data_exported', details: {'accounts': accounts.length, 'learning': includeLearning});
    return {
      'format': backupFormat,
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'accounts': accounts,
      'learning': learning,
    };
  }

  /// Imports a backup made by [exportData]. New accounts are added with their learning data.
  /// An account that already exists with the same id gets the learning data merged; a different
  /// account with the same username is skipped. Nothing is overwritten.
  Future<Map<String, dynamic>> importData(Map<String, dynamic> backup) async {
    final me = _requireAdmin();
    if (online) {
      if (backup['format'] != backupFormat || backup['accounts'] is! List) throw const AppError('err_BACKUP_FORMAT');
      final r = await _call('admin/import_backup', {'backup': backup});
      return {'added': r['added'], 'merged': r['merged'], 'skipped': (r['skipped'] as List? ?? const []).map((e) => '$e').toList()};
    }
    if (backup['format'] != backupFormat || backup['accounts'] is! List) throw const AppError('err_BACKUP_FORMAT');
    final learning = backup['learning'] is Map ? Map<String, dynamic>.from(backup['learning'] as Map) : <String, dynamic>{};
    var added = 0, merged = 0;
    final skipped = <String>[];
    for (final raw in (backup['accounts'] as List)) {
      if (raw is! Map) continue;
      final a = Map<String, dynamic>.from(raw);
      final id = a['id']?.toString() ?? '';
      final name = a['username']?.toString() ?? '';
      final hash = a['password'];
      final validHash = hash is Map && hash['hash'] is String && hash['salt'] is String;
      if (id.isEmpty || !usernamePattern.hasMatch(name) || !validHash) {
        skipped.add(name.isEmpty ? '?' : name);
        continue;
      }
      final existing = db.accountById(id);
      if (existing != null) {
        await _mergeLearning(id, learning[id]);
        merged++;
        continue;
      }
      if (db.accountByUsername(name) != null) {
        skipped.add(name);
        continue;
      }
      a['role'] = a['role'] == 'admin' ? 'admin' : 'student';
      a['status'] = a['status'] == 'blocked' ? 'blocked' : 'active';
      a['imported_at'] = DateTime.now().toUtc().toIso8601String();
      a['imported_by'] = me['id'];
      db.accounts.add(a);
      await _mergeLearning(id, learning[id]);
      added++;
    }
    await db.saveAccounts();
    await db.logAudit(me, 'data_imported', details: {'added': added, 'merged': merged, 'skipped': skipped.length});
    return {'added': added, 'merged': merged, 'skipped': skipped};
  }

  Future<void> _mergeLearning(String userId, Object? data) async {
    if (data is! Map) return;
    final d = Map<String, dynamic>.from(data);
    // attempts: union by id
    if (d['attempts'] is List) {
      final current = await store.read('attempts_$userId');
      final list = current is List ? [...current] : <dynamic>[];
      final ids = {for (final x in list) (x as Map)['id']};
      for (final x in d['attempts'] as List) {
        if (x is Map && !ids.contains(x['id'])) list.add(x);
      }
      await store.write('attempts_$userId', list);
    }
    if (d['bookmarks'] is Map) {
      final current = await store.read('bookmarks_$userId');
      final ids = <String>{
        if (current is Map) ...((current['ids'] as List?) ?? const []).map((e) => e.toString()),
        ...(((d['bookmarks'] as Map)['ids'] as List?) ?? const []).map((e) => e.toString()),
      };
      await store.write('bookmarks_$userId', {'ids': ids.toList()});
    }
    if (d['mistakes'] is List) {
      final current = await store.read('mistakes_$userId');
      final byId = <String, dynamic>{
        if (current is List)
          for (final m in current) (m as Map)['question_id'].toString(): m,
      };
      for (final m in d['mistakes'] as List) {
        if (m is Map) byId.putIfAbsent(m['question_id'].toString(), () => m);
      }
      await store.write('mistakes_$userId', byId.values.toList());
    }
    if (d['question_history'] is Map) {
      Map<String, String> seenOf(Object? v) => v is Map && v['seen'] is Map
          ? (v['seen'] as Map).map((k, x) => MapEntry(k.toString(), x.toString()))
          : <String, String>{};
      final merged = seenOf(await store.read('question_history_$userId'));
      seenOf(d['question_history']).forEach((k, v) {
        final cur = merged[k];
        if (cur == null || v.compareTo(cur) > 0) merged[k] = v;
      });
      await store.write('question_history_$userId', {'seen': merged});
    }
    if (d['study'] is Map) {
      final current = await store.read('study_$userId');
      if (current == null) await store.write('study_$userId', d['study']);
    }
  }

  // ---------------- analytics ----------------

  Future<List<Attempt>> _attemptsOf(String userId) async {
    final repo = ProgressRepository(store: store, userId: userId);
    await repo.load();
    return repo.attempts;
  }

  Map<String, dynamic>? _openSession(String userId) {
    for (final s in db.sessions.reversed) {
      if (s['user_id'] == userId && s['ended_at'] == null) return s;
    }
    return null;
  }

  bool _online(Map<String, dynamic>? s) {
    final hb = DateTime.tryParse(s?['last_heartbeat_at']?.toString() ?? '');
    return hb != null && DateTime.now().toUtc().difference(hb).inMinutes < 3;
  }

  static List<Map<String, dynamic>> _byDay(Iterable<DateTime> times) {
    final from = DateTime.now().subtract(const Duration(days: 30));
    final counts = <String, int>{};
    for (final t in times) {
      if (t.isBefore(from)) continue;
      final l = t.toLocal();
      final d = '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
      counts[d] = (counts[d] ?? 0) + 1;
    }
    final keys = counts.keys.toList()..sort();
    return [for (final k in keys) {'day': k, 'count': counts[k]}];
  }

  Future<Map<String, dynamic>> overview() async {
    await refresh();
    _requireAdmin();
    final now = DateTime.now().toUtc();
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day).toUtc();
    final all = <Attempt>[];
    for (final a in db.accounts) {
      all.addAll(await _attemptsOf(a['id'] as String));
    }
    final sims = all.where((a) => a.mode == TestMode.simulation).toList();
    final popular = <String, int>{};
    for (final a in all) {
      for (final r in a.answers) {
        popular[r.subjectId] = (popular[r.subjectId] ?? 0) + 1;
      }
    }
    final popularList = popular.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final byGroup = <String, Map<String, int>>{};
    var totalQuestions = 0;
    final bySubject = <String, int>{};
    for (final s in content.subjects) {
      final qs = (await content.allQuestions(s.id)).where((q) => q.isActive).toList();
      bySubject[s.id] = qs.length;
      totalQuestions += qs.length;
      byGroup[s.id] = {};
    }
    DateTime? ts(Object? v) => DateTime.tryParse(v?.toString() ?? '');
    return {
      'total_accounts': db.accounts.length,
      'students': db.accounts.where((a) => a['role'] == 'student').length,
      'admins': db.accounts.where((a) => a['role'] == 'admin').length,
      'active_accounts': db.accounts.where((a) => a['status'] == 'active').length,
      'blocked_accounts': db.accounts.where((a) => a['status'] == 'blocked').length,
      'new_accounts_7d': db.accounts.where((a) => (ts(a['created_at']) ?? DateTime(2000)).isAfter(now.subtract(const Duration(days: 7)))).length,
      'online_now': db.accounts.where((a) => _online(_openSession(a['id'] as String))).length,
      'active_today': db.accounts.where((a) => (ts(a['last_seen_at']) ?? DateTime(2000)).isAfter(startOfDay)).length,
      'tests_total': all.length,
      'answers_total': all.fold<int>(0, (s, a) => s + a.totalQuestions),
      'correct_total': all.fold<int>(0, (s, a) => s + a.correctCount),
      'avg_simulation': sims.isEmpty ? null : (sims.fold<int>(0, (s, a) => s + a.score) / sims.length * 10).round() / 10,
      'questions_total': totalQuestions,
      'questions_by_subject': bySubject,
      'logins_by_day': _byDay(db.authEvents.where((e) => e['event'] == 'login').map((e) => ts(e['at'])!).whereType<DateTime>()),
      'tests_by_day': _byDay(all.map((a) => a.finishedAt)),
      'popular_subjects': [
        for (final e in popularList.take(8)) {'subject_id': e.key, 'answers': e.value},
      ],
    };
  }

  /// Questions needed per subject: unique questions (one translation group) at any level that
  /// are available in every language of the subject.
  static const bankTarget = 2000;

  /// Progress towards [bankTarget] unique questions per subject.
  Future<List<Map<String, dynamic>>> bankProgress() async {
    _requireAdmin();
    final out = <Map<String, dynamic>>[];
    for (final s in content.subjects) {
      final groups = <String, List<Question>>{};
      for (final q in (await content.allQuestions(s.id)).where((q) => q.isActive)) {
        groups.putIfAbsent(ExamEngine.rotationKey(q), () => []).add(q);
      }
      bool advanced(List<Question> g) => g.every((q) => q.difficulty == Difficulty.advanced);
      bool complete(List<Question> g) => s.languages.every((l) => g.any((q) => q.lang == l));
      out.add({
        'subject_id': s.id,
        'target': bankTarget,
        'unique_questions': groups.length,
        'complete': groups.values.where(complete).length,
        'advanced_unique': groups.values.where(advanced).length,
        'advanced_complete': groups.values.where((g) => advanced(g) && complete(g)).length,
        'missing_translation': groups.values.where((g) => !complete(g)).length,
      });
    }
    return out;
  }

  bool _inRange(String? iso, DateTime? from, DateTime? to) {
    final t = DateTime.tryParse(iso ?? '');
    if (t == null) return from == null && to == null;
    if (from != null && t.isBefore(from.toUtc())) return false;
    if (to != null && !t.isBefore(to.toUtc())) return false;
    return true;
  }

  bool _matches(String? search, Iterable<Object?> fields) {
    if (search == null || search.trim().isEmpty) return true;
    final s = search.trim().toLowerCase();
    return fields.any((f) => (f?.toString().toLowerCase() ?? '').contains(s));
  }

  Future<List<Map<String, dynamic>>> users({String? search, String? status, String? role, DateTime? from, DateTime? to}) async {
    await refresh();
    _requireAdmin();
    final rows = <Map<String, dynamic>>[];
    for (final a in db.accounts) {
      if (!_matches(search, [a['username'], a['full_name'], a['school']])) continue;
      if (status != null && status.isNotEmpty && a['status'] != status) continue;
      if (role != null && role.isNotEmpty && a['role'] != role) continue;
      if ((from != null || to != null) && !_inRange(a['created_at'] as String?, from, to)) continue;
      final s = _openSession(a['id'] as String);
      final attempts = await _attemptsOf(a['id'] as String);
      final sims = attempts.where((x) => x.mode == TestMode.simulation).toList();
      final started = DateTime.tryParse(s?['started_at']?.toString() ?? '');
      rows.add({
        ...LocalDb.publicProfile(a),
        'created_by_username': db.accountById(a['created_by']?.toString() ?? '')?['username'],
        'current_session_start': s?['started_at'],
        'current_session_seconds': started == null ? null : DateTime.now().toUtc().difference(started).inSeconds,
        'online': _online(s),
        'tests_completed': attempts.length,
        'avg_simulation': sims.isEmpty ? null : (sims.fold<int>(0, (t, x) => t + x.score) / sims.length * 10).round() / 10,
      });
    }
    rows.sort((x, y) => (y['created_at'] as String? ?? '').compareTo(x['created_at'] as String? ?? ''));
    return rows;
  }

  Future<Map<String, dynamic>> userDetail(String userId) async {
    await refresh();
    _requireAdmin();
    final attempts = await _attemptsOf(userId);
    final sims = attempts.where((a) => a.mode == TestMode.simulation).toList();
    final subjects = <String, ({int answers, int correct})>{};
    for (final a in attempts) {
      for (final r in a.answers) {
        final p = subjects[r.subjectId] ?? (answers: 0, correct: 0);
        subjects[r.subjectId] = (answers: p.answers + 1, correct: p.correct + (r.isCorrect ? 1 : 0));
      }
    }
    final ordered = [...attempts]..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
    return {
      'sessions': [
        for (final s in db.sessions.reversed.where((s) => s['user_id'] == userId).take(200)) Map<String, dynamic>.from(s),
      ],
      'events': [
        for (final e in db.authEvents.reversed.where((e) => e['user_id'] == userId).take(300)) Map<String, dynamic>.from(e),
      ],
      'learning': {
        'tests': attempts.length,
        'simulations': sims.length,
        'answered': attempts.fold<int>(0, (s, a) => s + a.totalQuestions),
        'correct': attempts.fold<int>(0, (s, a) => s + a.correctCount),
        'avg_simulation': sims.isEmpty ? null : (sims.fold<int>(0, (s, a) => s + a.score) / sims.length * 10).round() / 10,
        'best_simulation': sims.isEmpty ? null : sims.map((a) => a.score).reduce((a, b) => a > b ? a : b),
        'study_seconds': attempts.fold<int>(0, (s, a) => s + a.durationSeconds),
        'subjects': [
          for (final e in subjects.entries.toList()..sort((a, b) => b.value.answers.compareTo(a.value.answers)))
            {'subject_id': e.key, 'answers': e.value.answers, 'correct': e.value.correct},
        ],
        'progress': [
          for (final a in ordered.length > 100 ? ordered.sublist(ordered.length - 100) : ordered)
            {
              'at': a.finishedAt.toUtc().toIso8601String(),
              'mode': a.mode.name,
              'score': a.score,
              'max': a.maxScore,
              'correct': a.correctCount,
              'total': a.totalQuestions,
            },
        ],
      },
    };
  }

  Future<List<Map<String, dynamic>>> authEvents(
      {String? search, String? event, DateTime? from, DateTime? to, bool adminsOnly = false}) async {
    await refresh();
    _requireAdmin();
    final rows = <Map<String, dynamic>>[];
    for (final e in db.authEvents.reversed) {
      final a = db.accountById(e['user_id'] as String);
      if (a == null) continue;
      if (!_matches(search, [a['username']])) continue;
      if (event != null && event.isNotEmpty && e['event'] != event) continue;
      if (!_inRange(e['at'] as String?, from, to)) continue;
      if (adminsOnly && a['role'] != 'admin') continue;
      rows.add({...e, 'username': a['username'], 'role': a['role']});
      if (rows.length >= 1000) break;
    }
    return rows;
  }

  Future<List<Map<String, dynamic>>> audit({String? search, String? action, DateTime? from, DateTime? to}) async {
    await refresh();
    _requireAdmin();
    final rows = <Map<String, dynamic>>[];
    for (final l in db.audit.reversed) {
      if (!_matches(search, [l['admin_username'], l['target_username'], l['action']])) continue;
      if (action != null && action.isNotEmpty && l['action'] != action) continue;
      if (!_inRange(l['at'] as String?, from, to)) continue;
      rows.add(Map<String, dynamic>.from(l));
      if (rows.length >= 1000) break;
    }
    return rows;
  }

  // ---------------- question bank ----------------

  Future<List<Question>> _bank({String? subjectId}) async {
    final out = <Question>[];
    for (final s in content.subjects) {
      if (subjectId != null && s.id != subjectId) continue;
      out.addAll(await content.allQuestions(s.id));
    }
    return out;
  }

  Future<List<Question>> questions({
    String? subjectId,
    String? lang,
    String? search,
    Difficulty? difficulty,
    String? topicId,
    int offset = 0,
    int limit = 50,
  }) async {
    _requireAdmin();
    final needle = search == null ? '' : normalizeText(search);
    final list = (await _bank(subjectId: subjectId))
        .where((q) => lang == null || q.lang == lang)
        .where((q) => difficulty == null || q.difficulty == difficulty)
        .where((q) => topicId == null || q.topicId == topicId)
        .where((q) => needle.isEmpty || normalizeText(q.text).contains(needle))
        .toList();
    return list.skip(offset).take(limit).toList();
  }

  Map<String, dynamic> _asItem(Question q) => {
        'subject_id': q.subjectId,
        'topic_id': q.topicId,
        'lang': q.lang,
        'difficulty': q.difficulty.name,
        'kind': q.kind == QuestionKind.multiple ? 'multiple' : 'single',
        'text': q.text,
        'options': q.options,
        'correct': q.correct,
        'explanation': q.explanation,
        'points': q.points,
        'translation_group': q.translationGroup,
      };

  Future<void> saveQuestion(Question q, {required bool isNew}) async {
    final me = _requireAdmin();
    if (online) {
      final item = _asItem(q);
      final errors = QuestionIO.validate(item, subjects: content.subjects.map((s) => s.id).toSet());
      if (errors.isNotEmpty) throw AppError('err_VALIDATION', errors.join('; '));
      await api!.post('admin/question_save', {
        'question': {...item, if (!isNew) 'id': q.id, 'is_active': q.isActive},
        'is_new': isNew,
      });
      await onQuestionsChanged?.call();
      return;
    }
    final errors = QuestionIO.validate(_asItem(q), subjects: content.subjects.map((s) => s.id).toSet());
    if (errors.isNotEmpty) throw AppError('err_VALIDATION', errors.join('; '));
    final key = QuestionIO.duplicateKey(_asItem(q));
    for (final other in await _bank(subjectId: q.subjectId)) {
      if (other.id != q.id && QuestionIO.duplicateKey(_asItem(other)) == key) throw const AppError('err_duplicate_question');
    }
    final saved = isNew
        ? Question(
            id: newUuid(),
            subjectId: q.subjectId,
            topicId: q.topicId,
            lang: q.lang,
            difficulty: q.difficulty,
            kind: q.kind,
            text: q.text,
            options: q.options,
            correct: q.correct,
            explanation: q.explanation,
            points: q.points,
            translationGroup: q.translationGroup,
            isActive: q.isActive,
          )
        : q;
    await content.upsertQuestions([saved]);
    await db.logAudit(me, isNew ? 'question_created' : 'question_updated', details: {'question_id': saved.id, 'subject_id': saved.subjectId});
  }

  Future<void> deleteQuestion(String id) async {
    final me = _requireAdmin();
    if (online) {
      await api!.post('admin/question_delete', {'id': id});
      await onQuestionsChanged?.call();
      return;
    }
    await content.deleteQuestion(id);
    await db.logAudit(me, 'question_deleted', details: {'question_id': id});
  }

  static double _similarity(String a, String b) {
    final x = normalizeText(a).split(' ').where((w) => w.isNotEmpty).toSet();
    final y = normalizeText(b).split(' ').where((w) => w.isNotEmpty).toSet();
    if (x.isEmpty || y.isEmpty) return 0;
    return x.intersection(y).length / x.union(y).length;
  }

  Future<List<Map<String, dynamic>>> similar(String text, String subjectId, String lang) async {
    _requireAdmin();
    final scored = [
      for (final q in await _bank(subjectId: subjectId))
        if (q.lang == lang) {'id': q.id, 'text': q.text, 'similarity': _similarity(text, q.text)},
    ].where((r) => (r['similarity'] as double) >= 0.5).toList()
      ..sort((a, b) => (b['similarity'] as double).compareTo(a['similarity'] as double));
    return scored.take(5).toList();
  }

  Future<Map<String, dynamic>> _import(List<Map<String, dynamic>> items, {required bool dryRun}) async {
    final me = _requireAdmin();
    if (online) {
      final r = await api!.post('admin/questions_import', {'items': items, 'dry_run': dryRun}, const Duration(seconds: 120));
      if (!dryRun) await onQuestionsChanged?.call();
      List<Map<String, dynamic>> rows(Object? v) =>
          v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];
      return {'inserted': r['inserted'], 'duplicates': rows(r['duplicates']), 'invalid': rows(r['invalid']), 'dry_run': dryRun};
    }
    final subjects = content.subjects.map((s) => s.id).toSet();
    final existing = <String>{};
    for (final q in await _bank()) {
      existing.add(QuestionIO.duplicateKey(_asItem(q)));
    }
    final inFile = <String>{};
    final duplicates = <Map<String, dynamic>>[];
    final invalid = <Map<String, dynamic>>[];
    final accepted = <Question>[];
    for (var i = 0; i < items.length; i++) {
      final item = QuestionIO.normalizeItem(items[i]);
      final errors = QuestionIO.validate(item, subjects: subjects);
      if (errors.isNotEmpty) {
        invalid.add({'index': i + 1, 'error': errors.join('; ')});
        continue;
      }
      final key = QuestionIO.duplicateKey(item);
      if (existing.contains(key)) {
        duplicates.add({'index': i + 1, 'reason': 'already in bank'});
        continue;
      }
      if (!inFile.add(key)) {
        duplicates.add({'index': i + 1, 'reason': 'duplicate inside file'});
        continue;
      }
      accepted.add(Question.fromJson({...item, 'id': newUuid(), 'is_active': true}));
    }
    if (!dryRun && accepted.isNotEmpty) {
      await content.upsertQuestions(accepted);
      await db.logAudit(me, 'questions_imported',
          details: {'inserted': accepted.length, 'duplicates': duplicates.length, 'invalid': invalid.length});
    }
    return {'inserted': accepted.length, 'duplicates': duplicates, 'invalid': invalid, 'dry_run': dryRun};
  }

  Future<Map<String, dynamic>> validateImport(List<Map<String, dynamic>> items) => _import(items, dryRun: true);

  Future<Map<String, dynamic>> importQuestions(List<Map<String, dynamic>> items) => _import(items, dryRun: false);

  Future<List<Map<String, dynamic>>> exportQuestions({String? subjectId, String? lang}) async {
    _requireAdmin();
    return [
      for (final q in await _bank(subjectId: subjectId))
        if (lang == null || q.lang == lang) _asItem(q),
    ];
  }

  // ---------------- notifications ----------------

  Future<void> sendNotification({String? targetUserId, required Map<String, String> title, required Map<String, String> body}) async {
    final me = _requireAdmin();
    if (online) {
      await _call('admin/notify', {'target_user_id': targetUserId, 'title': title, 'body': body});
      return;
    }
    db.notifications.insert(0, {
      'id': newUuid(),
      'target_user_id': targetUserId,
      'title': title,
      'body': body,
      'kind': 'admin',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'created_by': me['id'],
    });
    await db.saveNotifications();
    await db.logAudit(me, 'notification_sent',
        target: targetUserId == null ? null : db.accountById(targetUserId), details: {'title': title});
  }

  /// Ranking by best full-simulation score among accounts on this device.
  static Future<List<Map<String, dynamic>>> leaderboard(LocalDb db, LocalStore store, String? meId) async {
    final rows = <Map<String, dynamic>>[];
    for (final a in db.accounts) {
      if (a['status'] != 'active') continue;
      final perms = Map<String, dynamic>.from((a['permissions'] as Map?) ?? const {});
      if (perms['show_on_leaderboard'] == false) continue;
      final repo = ProgressRepository(store: store, userId: a['id'] as String);
      await repo.load();
      final sims = repo.simulations;
      if (sims.isEmpty) continue;
      final best = sims.map((s) => s.score).reduce((x, y) => x > y ? x : y);
      final lastAt = sims.map((s) => s.finishedAt).reduce((x, y) => x.isAfter(y) ? x : y);
      rows.add({
        'user_id': a['id'],
        'username': a['username'],
        'full_name': a['full_name'],
        'best_score': best,
        'tests': sims.length,
        'last_at': lastAt,
        'is_me': a['id'] == meId,
      });
    }
    rows.sort((x, y) {
      final c = (y['best_score'] as int).compareTo(x['best_score'] as int);
      return c != 0 ? c : (x['last_at'] as DateTime).compareTo(y['last_at'] as DateTime);
    });
    var rank = 0;
    int? prev;
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['best_score'] != prev) rank = i + 1;
      prev = rows[i]['best_score'] as int;
      rows[i]['rank'] = rank;
      rows[i].remove('last_at');
    }
    return rows.take(100).toList();
  }
}
