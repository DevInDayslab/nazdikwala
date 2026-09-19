import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/network/api_error_mapper.dart';

void main() {
  test('maps connection timeout as unreachable', () {
    final error = apiExceptionFromDio(
      DioException(
        requestOptions: RequestOptions(path: '/v1/vendors/me'),
        type: DioExceptionType.connectionTimeout,
      ),
    );

    expect(error.message, contains('internet connection'));
    expect(error.isUnreachable, isTrue);
  });

  test('does not treat 500 as unreachable', () {
    final error = apiExceptionFromDio(
      DioException(
        requestOptions: RequestOptions(path: '/v1/vendors/me'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/vendors/me'),
          statusCode: 500,
          data: {'message': 'boom'},
        ),
      ),
    );

    expect(error.isUnreachable, isFalse);
    expect(error.statusCode, 500);
  });
}
