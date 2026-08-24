import 'package:customer_app/core/network/api_error_mapper.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps connection timeout to a friendly message', () {
    final error = apiExceptionFromDio(
      DioException(
        requestOptions: RequestOptions(path: '/v1/auth/otp/request'),
        type: DioExceptionType.connectionTimeout,
      ),
    );

    expect(error.message, contains('Cannot reach the server'));
    expect(error.message, contains('internet connection'));
    expect(error.message, isNot(contains('Wi')));
  });

  test('maps connection error without WiFi wording', () {
    final error = apiExceptionFromDio(
      DioException(
        requestOptions: RequestOptions(path: '/v1/auth/otp/request'),
        type: DioExceptionType.connectionError,
      ),
    );

    expect(error.message, contains('Unable to reach the local API'));
    expect(error.message, contains('adb reverse'));
    expect(error.message, isNot(contains('Wi')));
  });
}
