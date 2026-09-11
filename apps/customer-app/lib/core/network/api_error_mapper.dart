import 'package:dio/dio.dart';

import '../config/device_config.dart';
import 'api_client.dart';

ApiException apiExceptionFromDio(DioException error) {
  if (error.error is ApiException) {
    return error.error as ApiException;
  }

  final serverUrl = DeviceConfig.apiBaseUrl;

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return ApiException(
        'Cannot reach the server at $serverUrl. '
        'Check your internet connection and try again.',
      );
    case DioExceptionType.connectionError:
      final isLocal =
          serverUrl.contains('127.0.0.1') || serverUrl.contains('localhost');
      return ApiException(
        isLocal
            ? 'Unable to reach the local API at $serverUrl. '
                'Keep the backend running and ensure adb reverse is set '
                '(adb reverse tcp:8080 tcp:8080), then tap Retry.'
            : 'Unable to connect to the server. '
                'Check your internet connection and try again.',
      );
    case DioExceptionType.badResponse:
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        final message = data['message'] as String;
        return ApiException(
          message.contains('Failed query:')
              ? 'Something went wrong. Please try again.'
              : message,
          statusCode: error.response?.statusCode,
        );
      }
      return ApiException(
        'Request failed (${error.response?.statusCode ?? 'unknown'}).',
        statusCode: error.response?.statusCode,
      );
    case DioExceptionType.cancel:
      return ApiException('Request was cancelled.');
    case DioExceptionType.badCertificate:
      return ApiException('Secure connection failed.');
    case DioExceptionType.unknown:
      return ApiException(
        error.message ?? 'Something went wrong. Please try again.',
      );
  }
}

Future<T> runApiRequest<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (error) {
    throw apiExceptionFromDio(error);
  }
}
