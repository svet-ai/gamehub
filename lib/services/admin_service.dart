import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'auth_service.dart';

/// Thin client for admin-only backend functions. The UI only shows these screens to admins, but the
/// real enforcement is server-side: `is_admin()` in every RPC/RLS policy and `requireAdmin` in Edge Functions.
class AdminService {
  AdminService(this.client);
  final SupabaseClient client;

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<Map<String, dynamic>> _users(Map<String, dynamic> body) => _guard(() async {
        final res = await client.functions.invoke('admin-users', body: body);
        return Map<String, dynamic>.from((res.data as Map?) ?? const {});
      });

  Future<Map<String, dynamic>> createUser({
    required String username,
    required String password,
    String? fullName,
    String? school,
    String? grade,
    String role = 'student',
    Map<String, bool>? permissions,
  }) =>
      _users({
        'action': 'create',
        'username': username,
        'password': password,
        'full_name': fullName,
        'school': school,
        'grade': grade,
        'role': role,
        'permissions': ?permissions,
      });

  Future<void> updateUser(String userId, {String? username, String? fullName, String? school, String? grade}) =>
      _users({
        'action': 'update',
        'user_id': userId,
        'username': ?username,
        'full_name': fullName,
        'school': school,
        'grade': grade,
      });

  Future<void> resetPassword(String userId, String password) =>
      _users({'action': 'reset_password', 'user_id': userId, 'password': password});
  Future<void> setBlocked(String userId, bool blocked) =>
      _users({'action': blocked ? 'block' : 'unblock', 'user_id': userId});
  Future<void> deleteUser(String userId) => _users({'action': 'delete', 'user_id': userId});
  Future<void> setPermissions(String userId, Map<String, bool> permissions) =>
      _users({'action': 'set_permissions', 'user_id': userId, 'permissions': permissions});
  Future<void> setRole(String userId, String role) => _users({'action': 'set_role', 'user_id': userId, 'role': role});

  Future<Map<String, dynamic>> overview() =>
      _guard(() async => Map<String, dynamic>.from(await client.rpc('admin_overview') as Map));

  /// Progress towards 3,000 unique Advanced questions per subject (server-side counts).
  Future<List<Map<String, dynamic>>> bankProgress() => _guard(() async =>
      ((await client.rpc('admin_bank_progress')) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList());

  Future<List<Map<String, dynamic>>> users({String? search, String? status, String? role, DateTime? from, DateTime? to}) =>
      _guard(() async {
        final rows = await client.rpc('admin_list_users', params: {
          'p_search': search,
          'p_status': status,
          'p_role': role,
          'p_from': from?.toUtc().toIso8601String(),
          'p_to': to?.toUtc().toIso8601String(),
        }) as List;
        return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
      });

  Future<Map<String, dynamic>> userDetail(String userId) => _guard(
      () async => Map<String, dynamic>.from(await client.rpc('admin_user_detail', params: {'p_user': userId}) as Map));

  Future<List<Map<String, dynamic>>> authEvents(
          {String? search, String? event, DateTime? from, DateTime? to, bool adminsOnly = false}) =>
      _guard(() async {
        final rows = await client.rpc('admin_auth_events', params: {
          'p_search': search,
          'p_event': event,
          'p_from': from?.toUtc().toIso8601String(),
          'p_to': to?.toUtc().toIso8601String(),
          'p_admins_only': adminsOnly,
        }) as List;
        return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
      });

  Future<List<Map<String, dynamic>>> audit({String? search, String? action, DateTime? from, DateTime? to}) =>
      _guard(() async {
        final rows = await client.rpc('admin_audit', params: {
          'p_search': search,
          'p_action': action,
          'p_from': from?.toUtc().toIso8601String(),
          'p_to': to?.toUtc().toIso8601String(),
        }) as List;
        return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
      });

  // ---------------- question bank ----------------

  Future<List<Question>> questions({
    String? subjectId,
    String? lang,
    String? search,
    Difficulty? difficulty,
    String? topicId,
    int offset = 0,
    int limit = 50,
  }) =>
      _guard(() async {
        var q = client.from('questions').select();
        if (subjectId != null) q = q.eq('subject_id', subjectId);
        if (lang != null) q = q.eq('lang', lang);
        if (difficulty != null) q = q.eq('difficulty', difficulty.name);
        if (topicId != null) q = q.eq('topic_id', topicId);
        if (search != null && search.trim().isNotEmpty) q = q.ilike('text', '%${search.trim()}%');
        final rows = await q.order('updated_at', ascending: false).range(offset, offset + limit - 1);
        return rows.map((r) => Question.fromJson(r)).toList();
      });

  Future<void> saveQuestion(Question q, {required bool isNew}) => _guard(() async {
        final data = q.toJson()..remove('id');
        if (isNew) {
          await client.from('questions').insert({...data, 'content_hash': ''});
        } else {
          await client.from('questions').update(data).eq('id', q.id);
        }
      });

  Future<void> deleteQuestion(String id) => _guard(() => client.from('questions').delete().eq('id', id));

  Future<List<Map<String, dynamic>>> similar(String text, String subjectId, String lang) => _guard(() async {
        final rows = await client.rpc('admin_similar_questions',
            params: {'p_text': text, 'p_subject': subjectId, 'p_lang': lang}) as List;
        return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
      });

  Future<Map<String, dynamic>> validateImport(List<Map<String, dynamic>> items) => _guard(() async =>
      Map<String, dynamic>.from(await client.rpc('admin_validate_questions', params: {'p_items': items}) as Map));

  Future<Map<String, dynamic>> importQuestions(List<Map<String, dynamic>> items) => _guard(() async =>
      Map<String, dynamic>.from(
          await client.rpc('admin_import_questions', params: {'p_items': items, 'p_dry_run': false}) as Map));

  /// Exports every question matching the filters (paged) as import-compatible JSON objects.
  Future<List<Map<String, dynamic>>> exportQuestions({String? subjectId, String? lang}) => _guard(() async {
        final out = <Map<String, dynamic>>[];
        const page = 1000;
        for (var from = 0;; from += page) {
          var q = client.from('questions').select(
              'subject_id, topic_id, lang, difficulty, kind, text, options, correct, explanation, points, translation_group');
          if (subjectId != null) q = q.eq('subject_id', subjectId);
          if (lang != null) q = q.eq('lang', lang);
          final rows = await q.order('id').range(from, from + page - 1);
          out.addAll(rows);
          if (rows.length < page) break;
        }
        return out;
      });

  Future<void> sendNotification({String? targetUserId, required Map<String, String> title, required Map<String, String> body}) =>
      _guard(() => client.from('notifications').insert({
            'target_user_id': targetUserId,
            'title': title,
            'body': body,
            'kind': 'admin',
          }));
}
