import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_service.dart';
import 'token_store.dart';

/// Thin wrapper over `package:http` that:
///   • resolves paths against the single Traefik base URL
///   • attaches `Authorization: Bearer <access>` to every request **except**
///     login/register/refresh
///   • on a 401, single-flight refreshes the access token and retries the
///     original request exactly once. If refresh itself fails, tokens are
///     cleared and `onForcedLogout` is invoked so the UI can route to /login.
class ApiClient {
  static const _publicPaths = <String>[
    '/api/users/login/',
    '/api/users/register/',
    '/api/users/refresh/',
  ];

  /// Hook for the auth layer to react to a refresh failure (typically: clear
  /// in-memory user state and navigate to /login). Set once at startup.
  static Future<void> Function()? onForcedLogout;

  static Future<String?>? _refreshFlight;

  static Uri resolve(String path, [Map<String, dynamic>? query]) {
    final base = Uri.parse(ApiConfig.baseUrl);
    final pathUri = Uri.parse(path);
    final qp = <String, String>{
      ...pathUri.queryParameters,
      if (query != null)
        for (final e in query.entries) e.key: e.value.toString(),
    };
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: pathUri.path,
      queryParameters: qp.isEmpty ? null : qp,
    );
  }

  static bool _isPublic(Uri uri) =>
      _publicPaths.any((p) => uri.path == p || uri.path.startsWith(p));

  static Map<String, String> _withAuth(
    Map<String, String>? extra, {
    required bool skipAuth,
  }) {
    final h = <String, String>{...?extra};
    if (!skipAuth) {
      final token = TokenStore.access;
      if (token != null && token.isNotEmpty) {
        h['Authorization'] = 'Bearer $token';
      }
    }
    return h;
  }

  static Future<String?> _refreshAccess() {
    final inflight = _refreshFlight;
    if (inflight != null) return inflight;

    final c = Completer<String?>();
    _refreshFlight = c.future;
    () async {
      try {
        final refresh = await TokenStore.getRefresh();
        if (refresh == null) {
          c.complete(null);
          return;
        }
        final newAccess = await AuthService.refreshToken(refresh);
        c.complete(newAccess);
      } catch (_) {
        await TokenStore.clear();
        try {
          await onForcedLogout?.call();
        } catch (_) {}
        c.complete(null);
      } finally {
        _refreshFlight = null;
      }
    }();
    return c.future;
  }

  static Future<http.Response> _send(
    Future<http.Response> Function(Map<String, String> headers) doRequest,
    Uri uri,
    Map<String, String>? headers,
  ) async {
    final skip = _isPublic(uri);
    final firstHeaders = _withAuth(headers, skipAuth: skip);
    final res = await doRequest(firstHeaders);
    if (res.statusCode != 401 || skip) return res;

    final newAccess = await _refreshAccess();
    if (newAccess == null) return res;
    return doRequest(_withAuth(headers, skipAuth: false));
  }

  // ── verbs ─────────────────────────────────────────────────────────────────

  static Future<http.Response> get(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) {
    final uri = resolve(path, query);
    return _send((h) => http.get(uri, headers: h), uri, headers);
  }

  static Future<http.Response> delete(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) {
    final uri = resolve(path, query);
    return _send((h) => http.delete(uri, headers: h), uri, headers);
  }

  static Future<http.Response> postRaw(
    String path, {
    Map<String, String>? headers,
  }) {
    final uri = resolve(path);
    return _send((h) => http.post(uri, headers: h), uri, headers);
  }

  static Future<http.Response> postJson(
    String path,
    Object? body, {
    Map<String, String>? headers,
  }) {
    final uri = resolve(path);
    final h = {'Content-Type': 'application/json', ...?headers};
    return _send(
      (hdr) => http.post(uri, headers: hdr, body: jsonEncode(body)),
      uri,
      h,
    );
  }

  static Future<http.Response> putJson(
    String path,
    Object? body, {
    Map<String, String>? headers,
  }) {
    final uri = resolve(path);
    final h = {'Content-Type': 'application/json', ...?headers};
    return _send(
      (hdr) => http.put(uri, headers: hdr, body: jsonEncode(body)),
      uri,
      h,
    );
  }

  static Future<http.Response> patchJson(
    String path,
    Object? body, {
    Map<String, String>? headers,
  }) {
    final uri = resolve(path);
    final h = {'Content-Type': 'application/json', ...?headers};
    return _send(
      (hdr) => http.patch(uri, headers: hdr, body: jsonEncode(body)),
      uri,
      h,
    );
  }

  /// Builder-style multipart so we can rebuild the request on a 401-retry —
  /// `http.MultipartRequest` consumes its file streams when sent and can't
  /// be re-used. Caller's [build] must produce a fresh request each call.
  static Future<http.StreamedResponse> sendMultipart(
    String path,
    http.MultipartRequest Function(Uri uri) build,
  ) async {
    final uri = resolve(path);
    final skip = _isPublic(uri);

    Future<http.StreamedResponse> dispatch() {
      final req = build(uri);
      req.headers.addAll(_withAuth(req.headers, skipAuth: skip));
      return req.send();
    }

    final res = await dispatch();
    if (res.statusCode != 401 || skip) return res;
    final newAccess = await _refreshAccess();
    if (newAccess == null) return res;
    return dispatch();
  }
}
