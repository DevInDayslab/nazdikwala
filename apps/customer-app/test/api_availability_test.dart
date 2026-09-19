import 'package:customer_app/core/network/api_availability.dart';
import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/network/api_error_mapper.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DioException timeout() {
    return DioException(
      requestOptions: RequestOptions(path: '/v1/home'),
      type: DioExceptionType.connectionTimeout,
    );
  }

  DioException http(int statusCode) {
    return DioException(
      requestOptions: RequestOptions(path: '/v1/home'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/v1/home'),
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

  test('502 trips the circuit, 500 does not', () async {
    final gateway = ApiAvailability();
    await expectLater(
      runApiRequest(() async => throw http(502), availability: gateway),
      throwsA(
        isA<ApiException>().having((e) => e.isUnreachable, 'unreachable', true),
      ),
    );
    expect(gateway.isUnreachable, isTrue);

    final server = ApiAvailability();
    await expectLater(
      runApiRequest(() async => throw http(500), availability: server),
      throwsA(
        isA<ApiException>().having(
          (e) => e.isUnreachable,
          'unreachable',
          false,
        ),
      ),
    );
    expect(server.isUnreachable, isFalse);
  });
}
