import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart' show AppError;

/// Where the online API is. Set at build time:
///   flutter build apk --dart-define=API_BASE_URL=https://example.kz/api
///   flutter build web --dart-define=API_BASE_URL=api
/// When it is empty the app works fully on the device, as before (and in tests).
class ApiConfig {
  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  /// Address of the website (download page, links). Defaults to the API's host.
  static const siteUrl = String.fromEnvironment('SITE_URL');

  static bool get enabled => baseUrl.isNotEmpty;

  /// The API base as an absolute address. A relative base like `api` is resolved against the
  /// page's own address, so the website works at the domain root and in a subfolder alike.
  static Uri? resolve([String? base]) {
    final b = base ?? baseUrl;
    if (b.isEmpty) return null;
    var uri = Uri.parse(b.endsWith('/') ? b : '$b/');
    if (!uri.hasScheme) uri = Uri.base.resolveUri(uri);
    return uri;
  }

  static Uri? site() {
    if (siteUrl.isNotEmpty) return Uri.parse(siteUrl);
    final api = resolve();
    if (api == null) return null;
    return api.resolve('../');
  }
}

/// JSON client for the ELANPLAIR-UP API. Errors arrive as [AppError] with the server's
/// translation key (`err_invalid_credentials`, `err_ADMIN_ONLY`, ...); a missing connection is
/// `err_network`, so callers can keep working offline and retry later.
class ApiClient {
  ApiClient(this.base, {http.Client? client, this.timeout = const Duration(seconds: 30)})
    : _http = client ?? http.Client(),
      insecure = base.scheme != 'https' && !_isLocal(base.host);

  final Uri base;

  /// True when the API is not on https (and not a local test server). Such a client never
  /// sends anything, so passwords and tokens cannot travel unencrypted; every call fails with
  /// `err_https_required`, and the app still starts and shows that message on the login screen.
  final bool insecure;
  final http.Client _http;
  final Duration timeout;

  /// Session token, kept in secure storage by [AuthService].
  String? token;

  static bool _isLocal(String host) => host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';

  Future<Map<String, dynamic>> post(String route, [Map<String, dynamic>? body, Duration? timeoutOverride]) async {
    if (insecure) throw const AppError('err_https_required');
    final uri = base.resolve(route);
    final http.Response res;
    try {
      res = await _http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
              'X-Auth-Token': ?token,
            },
            body: jsonEncode(body ?? const {}),
          )
          .timeout(timeoutOverride ?? timeout);
    } on TimeoutException {
      throw const AppError('err_network', 'timeout');
    } on http.ClientException catch (e) {
      throw AppError('err_network', e.message);
    } catch (e) {
      // SocketException / HandshakeException on mobile, XHR errors on the web.
      throw AppError('err_network', e.toString());
    }
    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      json = decoded is Map ? Map<String, dynamic>.from(decoded) : {'data': decoded};
    } catch (_) {
      if (res.statusCode >= 500 || res.statusCode == 0) throw AppError('err_server', 'HTTP ${res.statusCode}');
      throw AppError('err_network', 'HTTP ${res.statusCode}'); // e.g. a captive portal page
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return json;
    final key = json['error'];
    if (key is String && key.startsWith('err_')) throw AppError(key, json['detail']?.toString());
    throw AppError('err_server', 'HTTP ${res.statusCode}');
  }

  /// True for errors that mean "try again later" (no connection, server busy).
  static bool isTransient(Object e) =>
      e is AppError && (e.code == 'err_network' || e.code == 'err_server' || e.code == 'err_LOCKED_OUT');

  /// True when the server says this session is no longer valid.
  static bool isSignedOut(Object e) =>
      e is AppError &&
      const {'err_UNAUTHENTICATED', 'err_session_expired', 'err_no_profile', 'err_blocked'}.contains(e.code);

  void close() => _http.close();

  @visibleForTesting
  http.Client get client => _http;
}
