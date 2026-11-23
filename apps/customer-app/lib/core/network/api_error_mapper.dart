import 'dart:io';

import 'package:dio/dio.dart';

import '../config/device_config.dart';
import 'api_availability.dart';
import 'api_client.dart';

ApiException apiExceptionFromDio(DioException error) {
  if (error.error is ApiException) {
    final existing = error.error as ApiException;
    if (isUnreachableHttpStatus(existing.statusCode) &&
        !existing.isUnreachable) {
      return ApiException(
        existing.message,
        statusCode: existing.statusCode,
        isUnreachable: true,
      );
    }
    return existing;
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
        isUnreachable: true,
      );
    case DioExceptionType.connectionError:
      final isLocal = DeviceConfig.isLocalDevApiUrl(serverUrl);
      return ApiException(
        isLocal
            ? 'Unable to reach the local API at $serverUrl. '
                  'Keep the backend running, then tap Retry.'
            : 'Unable to connect to the server. '
                  'Check your internet connection and try again.',
        isUnreachable: true,
      );
    case DioExceptionType.badResponse:
      final statusCode = error.response?.statusCode;
      final unreachable = isUnreachableHttpStatus(statusCode);
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        final message = data['message'] as String;
        return ApiException(
          message.contains('Failed query:')
              ? 'Something went wrong. Please try again.'
              : message,
          statusCode: statusCode,
          isUnreachable: unreachable,
          code: data['code'] is String ? data['code'] as String : null,
        );
      }
      return ApiException(
        unreachable
            ? apiUnreachableMessage
            : 'Request failed (${statusCode ?? 'unknown'}).',
        statusCode: statusCode,
        isUnreachable: unreachable,
      );
    case DioExceptionType.cancel:
      return ApiException('Request was cancelled.');
    case DioExceptionType.badCertificate:
      return ApiException('Secure connection failed.');
    case DioExceptionType.unknown:
      final socket = error.error is SocketException;
      return ApiException(
        socket
            ? apiUnreachableMessage
            : error.message ?? 'Something went wrong. Please try again.',
        isUnreachable: socket,
      );
  }
}

Future<T> runApiRequest<T>(
  Future<T> Function() request, {
  ApiAvailability? availability,
}) async {
  if (availability?.isUnreachable == true) {
    throw ApiException(apiUnreachableMessage, isUnreachable: true);
  }
  try {
    final result = await request();
    availability?.markReachable();
    return result;
  } on DioException catch (error) {
    final mapped = apiExceptionFromDio(error);
    if (mapped.isUnreachable) {
      availability?.markUnreachable();
    }
    throw mapped;
  }
}
