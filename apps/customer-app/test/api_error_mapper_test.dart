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
    expect(error.isUnreachable, isTrue);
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
    expect(error.message, contains('Keep the backend running'));
    expect(error.isUnreachable, isTrue);
    expect(error.message, isNot(contains('Wi')));
  });

  test('treats 504 as unreachable', () {
    final error = apiExceptionFromDio(
      DioException(
        requestOptions: RequestOptions(path: '/v1/home'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/home'),
          statusCode: 504,
        ),
      ),
    );

    expect(error.isUnreachable, isTrue);
  });

  test('hides raw SQL from failed query responses', () {
    final error = apiExceptionFromDio(
      DioException(
        requestOptions: RequestOptions(path: '/v1/me/subscriptions'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/me/subscriptions'),
          statusCode: 500,
          data: {
            'message':
                'Failed query: select "id" from "subscriptions" where "user_id" = \$1',
          },
        ),
      ),
    );

    expect(error.message, 'Something went wrong. Please try again.');
    expect(error.message, isNot(contains('Failed query')));
    expect(error.statusCode, 500);
  });
}
