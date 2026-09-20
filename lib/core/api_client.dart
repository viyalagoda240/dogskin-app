import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'config.dart';
import 'token_storage.dart';

/// Talks to the DogSkin API.
/// - adds the Bearer token to every request
/// - refreshes the access token automatically BEFORE it expires
///   (so image uploads never fail half-way because of an expired token)
/// - if the session is gone, calls [onSessionExpired] (-> back to login)
class ApiClient {
  final TokenStorage storage;
  late final Dio _dio;
  late final Dio _plain; // no interceptors, used for refresh
  Future<bool>? _refreshing;
  void Function()? onSessionExpired;

  ApiClient(this.storage) {
    final options = BaseOptions(
      baseUrl: '${AppConfig.apiBaseUrl}/api',
      // long timeouts: a free cloud server may need ~1 minute to wake up
      connectTimeout: const Duration(seconds: 45),
      receiveTimeout: const Duration(seconds: 90),
      sendTimeout: const Duration(seconds: 120),
    );
    _dio = Dio(options);
    _plain = Dio(options);

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        var token = await storage.accessToken;
        if (token != null && _expiresSoon(token)) {
          if (await refresh()) token = await storage.accessToken;
        }
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) async {
        final code = _errorCode(error);
        final retried = error.requestOptions.extra['retried'] == true;
        final isJsonBody = error.requestOptions.data is! FormData; // FormData can't be re-sent
        if (error.response?.statusCode == 401 && code == 'TOKEN_EXPIRED' && !retried && isJsonBody) {
          if (await refresh()) {
            final req = error.requestOptions
              ..extra['retried'] = true
              ..headers['Authorization'] = 'Bearer ${await storage.accessToken}';
            try {
              return handler.resolve(await _dio.fetch(req));
            } on DioException catch (e) {
              return handler.next(e);
            }
          }
        }
        if (error.response?.statusCode == 401 &&
            (code == 'TOKEN_EXPIRED' || code == 'TOKEN_INVALID' || code == 'UNAUTHORIZED') &&
            !(await storage.hasSession)) {
          onSessionExpired?.call();
        }
        handler.next(error);
      },
    ));
  }

  static String? _errorCode(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) return (data['error'] as Map)['code']?.toString();
    return null;
  }

  /// true if the JWT expires in the next 60 seconds
  static bool _expiresSoon(String jwt) {
    try {
      final parts = jwt.split('.');
      final payload = json.decode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      final exp = DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000);
      return exp.isBefore(DateTime.now().add(const Duration(seconds: 60)));
    } catch (_) {
      return false;
    }
  }

  /// Get a new token pair. Only one refresh runs at a time.
  Future<bool> refresh() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    final rt = await storage.refreshToken;
    if (rt == null) return false;
    try {
      final r = await _plain.post('/auth/refresh', data: {'refresh_token': rt});
      await storage.save(r.data['access_token'], r.data['refresh_token']);
      return true;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        await storage.clear();
        onSessionExpired?.call();
      }
      return false;
    }
  }

  // ---------- simple helpers that always throw ApiException ----------
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _wrap(() => _dio.get(path, queryParameters: _clean(query)));

  Future<Map<String, dynamic>> post(String path, {Object? data}) => _wrap(() => _dio.post(path, data: data));

  Future<Map<String, dynamic>> patch(String path, {Object? data}) => _wrap(() => _dio.patch(path, data: data));

  Future<Map<String, dynamic>> put(String path, {Object? data}) => _wrap(() => _dio.put(path, data: data));

  Future<Map<String, dynamic>> delete(String path, {Object? data, Map<String, dynamic>? query}) =>
      _wrap(() => _dio.delete(path, data: data, queryParameters: _clean(query)));

  Future<Map<String, dynamic>> _wrap(Future<Response> Function() call) async {
    try {
      final r = await call();
      final data = r.data;
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Map<String, dynamic>? _clean(Map<String, dynamic>? q) =>
      q == null ? null : (Map.of(q)..removeWhere((_, v) => v == null));

  /// '/uploads/scans/x.jpg' -> 'http://server:4000/uploads/scans/x.jpg'
  static String? fileUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return '${AppConfig.apiBaseUrl}$path';
  }
}
