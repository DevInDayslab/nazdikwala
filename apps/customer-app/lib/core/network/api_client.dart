import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/access_token_lifetime.dart';
import '../config/device_config.dart';
import '../storage/local_preferences.dart';
import '../storage/token_storage.dart';
import 'api_availability.dart';
import 'api_error_mapper.dart';
import 'response_cache.dart';

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.isUnreachable = false,
    this.code,
  });

  final String message;
  final int? statusCode;
  final bool isUnreachable;
  final String? code;

  bool get isUnauthorized => statusCode == 401;

  bool get isAccountDisabled =>
      code == 'ACCOUNT_DISABLED' ||
      (statusCode == 403 && message.toLowerCase().contains('disabled'));

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this._tokenStorage, {ApiAvailability? availability, this.cache})
    : availability = availability ?? ApiAvailability() {
    _dio = Dio(
      BaseOptions(
        baseUrl: DeviceConfig.apiBaseUrl,
        connectTimeout: apiConnectTimeout,
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _refreshDio = Dio(
      BaseOptions(
        baseUrl: DeviceConfig.apiBaseUrl,
        connectTimeout: apiConnectTimeout,
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final isRefreshRequest = options.path.contains('/auth/refresh');
          var token = await _tokenStorage.getAccessToken();
          if (!isRefreshRequest &&
              accessTokenNeedsRefresh(token) &&
              (await _tokenStorage.getRefreshToken())?.isNotEmpty == true) {
            await _refreshAccessToken();
            token = await _tokenStorage.getAccessToken();
          }
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final alreadyRetried = error.requestOptions.extra['retried'] == true;
          final isRefreshRequest = error.requestOptions.path.contains(
            '/auth/refresh',
          );

          if (statusCode == 401 && !alreadyRetried && !isRefreshRequest) {
            final refreshed = await _refreshAccessToken();
            if (refreshed) {
              try {
                final requestOptions = error.requestOptions;
                requestOptions.extra['retried'] = true;
                final token = await _tokenStorage.getAccessToken();
                if (token != null && token.isNotEmpty) {
                  requestOptions.headers['Authorization'] = 'Bearer $token';
                }
                final response = await _dio.fetch(requestOptions);
                handler.resolve(response);
                return;
              } on DioException catch (retryError) {
                error = retryError;
              }
            }
          }

          final data = error.response?.data;
          if (data is Map && data['message'] is String) {
            handler.next(
              DioException(
                requestOptions: error.requestOptions,
                response: error.response,
                type: error.type,
                error: ApiException(
                  data['message'] as String,
                  statusCode: error.response?.statusCode,
                  code: data['code'] is String ? data['code'] as String : null,
                ),
              ),
            );
            return;
          }
          handler.next(error);
        },
      ),
    );
  }

  final TokenStorage _tokenStorage;
  final ApiAvailability availability;
  final ResponseCache? cache;
  final _revalidating = <String>{};
  late final Dio _dio;
  late final Dio _refreshDio;
  Future<bool>? _refreshFuture;

  Dio get dio => _dio;

  Future<bool> _refreshAccessToken() {
    final inFlight = _refreshFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _performRefresh();
    _refreshFuture = future;
    return future.whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<bool> refreshSession() => _refreshAccessToken();

  Future<bool> _performRefresh() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data ?? {};
      final accessToken = data['accessToken'] as String? ?? '';
      final nextRefreshToken = data['refreshToken'] as String? ?? refreshToken;
      if (accessToken.isEmpty) {
        return false;
      }
      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: nextRefreshToken,
      );
      return true;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        await _tokenStorage.clear();
        return false;
      }
      final mapped = apiExceptionFromDio(error);
      if (mapped.isUnreachable) {
        availability.markUnreachable();
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> probeHealth() async {
    try {
      final response = await _refreshDio.get<Map<String, dynamic>>(
        '/health',
        options: Options(
          receiveTimeout: apiConnectTimeout,
          sendTimeout: apiConnectTimeout,
        ),
      );
      if (response.statusCode == 200) {
        availability.markReachable();
        return true;
      }
      availability.markUnreachable();
      return false;
    } catch (_) {
      availability.markUnreachable();
      return false;
    }
  }

  Future<T> _run<T>(Future<T> Function() request) {
    return runApiRequest(request, availability: availability);
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    final cache = this.cache;
    if (cache == null || !ResponseCache.isCacheable(path)) {
      return _run(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          path,
          queryParameters: queryParameters,
        );
        return response.data ?? {};
      });
    }

    final key = ResponseCache.keyFor(path, queryParameters);
    final cached = cache.read(key);
    if (cached == null) {
      return _fetchAndCache(cache, key, path, queryParameters, null);
    }
    if (!cache.isFresh(cached) && _revalidating.add(key)) {
      unawaited(_revalidate(cache, key, path, queryParameters, cached));
    }
    return Future.value(jsonDecode(cached.body) as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> _fetchAndCache(
    ResponseCache cache,
    String key,
    String path,
    Map<String, dynamic>? queryParameters,
    CachedResponse? cached,
  ) {
    return _run(() async {
      final etag = cached?.etag;
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: Options(
          headers: {'If-None-Match': ?etag},
          validateStatus: (status) =>
              status != null &&
              ((status >= 200 && status < 300) || status == 304),
        ),
      );
      if (response.statusCode == 304 && cached != null) {
        await cache.write(key, cached.body, etag);
        return jsonDecode(cached.body) as Map<String, dynamic>;
      }
      final data = response.data as Map<String, dynamic>? ?? {};
      await cache.write(key, jsonEncode(data), response.headers.value('etag'));
      return data;
    });
  }

  Future<void> _revalidate(
    ResponseCache cache,
    String key,
    String path,
    Map<String, dynamic>? queryParameters,
    CachedResponse cached,
  ) async {
    try {
      final data = await _fetchAndCache(
        cache,
        key,
        path,
        queryParameters,
        cached,
      );
      if (jsonEncode(data) != cached.body) cache.revision.value++;
    } on Object {
      // Offline or a server error: the cached copy stays on screen.
    } finally {
      _revalidating.remove(key);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) {
    return _run(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: body ?? const <String, dynamic>{},
        queryParameters: queryParameters,
        options: headers == null ? null : Options(headers: headers),
      );
      cache?.markStale();
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _run(() async {
      final response = await _dio.put<Map<String, dynamic>>(path, data: body);
      cache?.markStale();
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _run(() async {
      final response = await _dio.patch<Map<String, dynamic>>(path, data: body);
      cache?.markStale();
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _run(() async {
      final response = await _dio.delete<Map<String, dynamic>>(
        path,
        data: body,
      );
      cache?.markStale();
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> putBytes(
    String path, {
    required List<int> bytes,
    required String contentType,
  }) {
    return _run(() async {
      final payload = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
      final response = await _dio.put<Map<String, dynamic>>(
        path,
        data: payload,
        options: Options(
          contentType: contentType,
          headers: {Headers.contentLengthHeader: payload.length},
        ),
      );
      cache?.markStale();
      return response.data ?? {};
    });
  }

  Future<Uint8List> getBytes(String path) async {
    return _run(() async {
      final requestPath = path.startsWith('http')
          ? path
          : path.startsWith('/')
          ? path
          : '/$path';
      final response = await _dio.get<List<int>>(
        requestPath,
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    });
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => TokenStorage(ref.watch(sharedPreferencesProvider)),
);

final apiAvailabilityProvider = Provider<ApiAvailability>((ref) {
  final availability = ApiAvailability();
  ref.onDispose(availability.dispose);
  return availability;
});

final responseCacheProvider = Provider<ResponseCache>(
  (ref) => ResponseCache(ref.watch(sharedPreferencesProvider)),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    ref.watch(tokenStorageProvider),
    availability: ref.read(apiAvailabilityProvider),
    cache: ref.watch(responseCacheProvider),
  ),
);
