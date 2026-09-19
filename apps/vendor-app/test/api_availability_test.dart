import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/network/api_availability.dart';
import 'package:vendor_app/core/network/api_client.dart';
import 'package:vendor_app/core/network/api_error_mapper.dart';
import 'package:dio/dio.dart';

void main() {
  DioException timeout() {
    return DioException(
      requestOptions: RequestOptions(path: '/v1/vendors/me'),
      type: DioExceptionType.connectionTimeout,
    );
  }

  DioException http(int statusCode) {
    return DioException(
      requestOptions: RequestOptions(path: '/v1/vendors/me'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/v1/vendors/me'),
        statusCode: statusCode,
      ),
    );
  }

  test('first timeout opens the circuit', () async {
    final availability = ApiAvailability();
    await expectLater(
      runApiRequest(() async => throw timeout(), availability: availability),
      throwsA(
        isA<ApiException>().having((e) => e.isUnreachable, 'unreachable', true),
      ),
    );
    expect(availability.isUnreachable, isTrue);
  });

  test('open circuit fails fast without running the request', () async {
    final availability = ApiAvailability()..markUnreachable();
    var calls = 0;
    await expectLater(
      runApiRequest(() async {
        calls += 1;
        return 1;
      }, availability: availability),
      throwsA(
        isA<ApiException>().having((e) => e.isUnreachable, 'unreachable', true),
      ),
    );
    expect(calls, 0);
  });

  test('success after retry closes the circuit', () async {
    final availability = ApiAvailability()..markUnreachable();
    availability.markReachable();
    final value = await runApiRequest(
      () async => 7,
      availability: availability,
    );
    expect(value, 7);
    expect(availability.isUnreachable, isFalse);
  });

  test('502 trips the circuit, 400 does not', () async {
    final gateway = ApiAvailability();
    await expectLater(
      runApiRequest(() async => throw http(503), availability: gateway),
      throwsA(
        isA<ApiException>().having((e) => e.isUnreachable, 'unreachable', true),
      ),
    );
    expect(gateway.isUnreachable, isTrue);

    final clientError = ApiAvailability();
    await expectLater(
      runApiRequest(() async => throw http(400), availability: clientError),
      throwsA(
        isA<ApiException>().having(
          (e) => e.isUnreachable,
          'unreachable',
          false,
        ),
      ),
    );
    expect(clientError.isUnreachable, isFalse);
  });
}
