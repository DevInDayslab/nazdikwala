import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/device_config.dart';
import '../storage/local_preferences.dart';
import '../storage/token_storage.dart';
import 'api_error_mapper.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this._tokenStorage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: DeviceConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _refreshDio = Dio(
      BaseOptions(
        baseUrl: DeviceConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final alreadyRetried = error.requestOptions.extra['retried'] == true;
          final isRefreshRequest =
              error.requestOptions.path.contains('/auth/refresh');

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
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    return runApiRequest(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
      );
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) {
    return runApiRequest(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: body ?? const <String, dynamic>{},
        queryParameters: queryParameters,
        options: headers == null ? null : Options(headers: headers),
      );
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return runApiRequest(() async {
      final response = await _dio.put<Map<String, dynamic>>(
        path,
        data: body,
      );
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return runApiRequest(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        path,
        data: body,
      );
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return runApiRequest(() async {
      final response = await _dio.delete<Map<String, dynamic>>(
        path,
        data: body,
      );
      return response.data ?? {};
    });
  }

  Future<Map<String, dynamic>> putBytes(
    String path, {
    required List<int> bytes,
    required String contentType,
  }) {
    return runApiRequest(() async {
      final payload =
          bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
      final response = await _dio.put<Map<String, dynamic>>(
        path,
        data: payload,
        options: Options(
          contentType: contentType,
          headers: {
            Headers.contentLengthHeader: payload.length,
          },
        ),
      );
      return response.data ?? {};
    });
  }

  Future<Uint8List> getBytes(String path) async {
    return runApiRequest(() async {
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

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(tokenStorageProvider)),
);
