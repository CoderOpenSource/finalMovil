// lib/services/core/api_client.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'token_storage.dart';
import 'session_bus.dart';

enum ResponseType { json, text, bytes }

class ApiException implements Exception {
  final int status;
  final dynamic data;
  final String message;
  ApiException(this.status, this.data, this.message);
  @override
  String toString() => 'ApiException($status): $message';
}

class ApiClient {
  final http.Client _client;
  final TokenStorage _storage;
  final Duration timeout;
  late final String _baseUrl;

  // Rutas públicas
  bool _isPublic(String path) {
    final p = _normalize(path);
    final pubs = <RegExp>[
      RegExp(r'(^|/)(api/)?login/?$'),
      RegExp(r'(^|/)(api/)?register/?$'),
      RegExp(r'(^|/)(api/)?auth/refresh/?$'),
      RegExp(r'(^|/)(api/)?token/refresh/?$'),
    ];
    return pubs.any((re) => re.hasMatch(p));
  }

  ApiClient({
    http.Client? client,
    TokenStorage? storage,
    this.timeout = const Duration(seconds: 15),
  })  : _client = client ?? http.Client(),
        _storage = storage ?? TokenStorage() {
    final raw = dotenv.env['API_URL'] ?? '';
    _baseUrl = raw.replaceAll(RegExp(r'/+$'), '');
    if (_baseUrl.isEmpty) {
      throw StateError('Falta API_URL en .env');
    }

    // 👀 DEBUG: ver a qué base URL apunta
    print('[ApiClient] BASE URL: $_baseUrl');
  }

  // ---------- Normalización de paths ----------
  String _normalize(String path) {
    var p = path.trim().toLowerCase();
    p = p.replaceFirst(RegExp(r'^/*'), '/');
    p = p.replaceAll(RegExp(r'/+'), '/');
    return p;
  }

  // ---------- URL builder ----------
  Uri _url(String path, [Map<String, String>? query]) {
    final p = _normalize(path);
    final u = Uri.parse('$_baseUrl$p');
    return (query == null || query.isEmpty)
        ? u
        : u.replace(queryParameters: {...u.queryParameters, ...query});
  }

  // ——— Session helpers públicos ———
  Future<Map<String, dynamic>?> getUser() => _storage.getUser();

  // ---------- Headers / Body ----------
  Map<String, String> _headers({
    Map<String, String>? base,
    String? token,
    Object? body,
    ResponseType type = ResponseType.json,
  }) {
    final h = <String, String>{};
    if (base != null) h.addAll(base);

    h.putIfAbsent(
      'Accept',
      () => type == ResponseType.bytes
          ? 'application/octet-stream, */*'
          : 'application/json, */*',
    );

    if (body != null &&
        body is! Uint8List &&
        body is! List<int> &&
        body is! String) {
      h.putIfAbsent('Content-Type', () => 'application/json');
    }

    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  dynamic _body(Object? body) {
    if (body == null) return null;
    if (body is Uint8List || body is List<int> || body is String) return body;
    return jsonEncode(body);
  }

  Future<dynamic> _read(http.Response res, ResponseType t) async {
    if (res.statusCode == 204) return null;
    switch (t) {
      case ResponseType.bytes:
        return res.bodyBytes;
      case ResponseType.text:
        return res.body;
      case ResponseType.json:
      default:
        if (res.body.isEmpty) return null;
        try {
          return jsonDecode(res.body);
        } catch (_) {
          return res.body;
        }
    }
  }

  ApiException _err(int status, dynamic data) {
    String msg = 'HTTP $status';

    if (data is Map) {
      msg = (data['detail'] ??
              data['message'] ??
              data['error'] ??
              data.values.firstWhere(
                (v) => v is String && v.isNotEmpty,
                orElse: () => msg,
              ))
          .toString();
    } else if (data is List && data.isNotEmpty) {
      final first = data.first;
      if (first is String && first.isNotEmpty) msg = first;
    } else if (data is String && data.isNotEmpty) {
      msg = data;
    }

    return ApiException(status, data, msg);
  }

  // ---------- Refresh token ----------
  Future<bool> _tryRefresh() async {
    final refresh = await _storage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;

    final u = _url('/token/refresh/');
    try {
      final res = await _client
          .post(
            u,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh': refresh}),
          )
          .timeout(timeout);

      final data = await _read(res, ResponseType.json);
      if (res.statusCode < 200 || res.statusCode >= 300) return false;

      final access = (data is Map) ? (data['access'] as String?) : null;
      if (access == null || access.isEmpty) return false;

      final user = await _storage.getUser();
      await _storage.saveSession(access: access, refresh: refresh, user: user);
      return true;
    } catch (_) {
      await _storage.clearSession();
      return false;
    }
  }

  // ---------- Request genérico ----------
  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) async {
    final normalizedPath = _normalize(path);
    final protected = !_isPublic(normalizedPath);
    final token = protected ? await _storage.getAccessToken() : null;

    final uri = _url(normalizedPath, query);
    final hdr = _headers(
      base: headers,
      token: token,
      body: body,
      type: responseType,
    );

    // 👀 DEBUG: ver a dónde apunta cada request
    print(
      '[ApiClient] $method => $uri (protected: $protected, token: ${token != null && token.isNotEmpty})',
    );

    Future<http.Response> doFetch() {
      switch (method) {
        case 'POST':
          return _client
              .post(uri, headers: hdr, body: _body(body))
              .timeout(timeout);
        case 'PUT':
          return _client
              .put(uri, headers: hdr, body: _body(body))
              .timeout(timeout);
        case 'PATCH':
          return _client
              .patch(uri, headers: hdr, body: _body(body))
              .timeout(timeout);
        case 'DELETE':
          return _client
              .delete(uri, headers: hdr, body: _body(body))
              .timeout(timeout);
        default:
          return _client.get(uri, headers: hdr).timeout(timeout);
      }
    }

    try {
      var res = await doFetch();
      var data = await _read(res, responseType);

      if (res.statusCode == 401 && protected) {
        final refreshed = await _tryRefresh();
        if (refreshed) {
          final newToken = await _storage.getAccessToken();
          final retryHdr = _headers(
            base: headers,
            token: newToken,
            body: body,
            type: responseType,
          );

          print(
            '[ApiClient] 401 → reintentando con token refrescado: $method $uri',
          );

          switch (method) {
            case 'POST':
              res = await _client
                  .post(uri, headers: retryHdr, body: _body(body))
                  .timeout(timeout);
              break;
            case 'PUT':
              res = await _client
                  .put(uri, headers: retryHdr, body: _body(body))
                  .timeout(timeout);
              break;
            case 'PATCH':
              res = await _client
                  .patch(uri, headers: retryHdr, body: _body(body))
                  .timeout(timeout);
              break;
            case 'DELETE':
              res = await _client
                  .delete(uri, headers: retryHdr, body: _body(body))
                  .timeout(timeout);
              break;
            default:
              res = await _client
                  .get(uri, headers: retryHdr)
                  .timeout(timeout);
          }
          data = await _read(res, responseType);
        } else {
          sessionBus.triggerExpired();
          throw _err(401, data);
        }
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw _err(res.statusCode, data);
      }

      return data;
    } on TimeoutException {
      throw _err(0, {'detail': 'Tiempo de espera agotado'});
    }
  }

  // ---------- Helpers HTTP ----------
  Future<dynamic> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) =>
      request(
        path,
        method: 'GET',
        query: query,
        headers: headers,
        responseType: responseType,
      );

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) =>
      request(
        path,
        method: 'POST',
        body: body,
        headers: headers,
        responseType: responseType,
      );

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) =>
      request(
        path,
        method: 'PUT',
        body: body,
        headers: headers,
        responseType: responseType,
      );

  Future<dynamic> patch(
    String path, {
    Object? body,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) =>
      request(
        path,
        method: 'PATCH',
        body: body,
        headers: headers,
        responseType: responseType,
      );

  Future<dynamic> delete(
    String path, {
    Object? body,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) =>
      request(
        path,
        method: 'DELETE',
        body: body,
        headers: headers,
        responseType: responseType,
      );

  /// 🔥 NUEVO: helper para descargas (PDF / Excel / binarios)
  Future<Uint8List> getBytes(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    final data = await request(
      path,
      method: 'GET',
      query: query,
      headers: headers,
      responseType: ResponseType.bytes,
    );
    // _read devuelve Uint8List en ResponseType.bytes
    return data as Uint8List;
  }
}

final api = ApiClient();
