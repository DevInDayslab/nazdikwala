import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/config/device_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AppConfig defaults to localhost before device asset load', () {
    expect(AppConfig.apiBaseUrl, 'http://localhost:8080');
    expect(AppConfig.defaultUseApi, isTrue);
  });

  test('plain flutter run without MSG91 uses backend OTP', () {
    expect(AppConfig.useDevOtp, isFalse);
    expect(DeviceConfig.useMsg91Widget, isFalse);
    expect(DeviceConfig.isLocalDevApi, isTrue);
    expect(DeviceConfig.useBackendOtp, isTrue);
  });

  test('remote API without MSG91 does not use backend OTP', () {
    expect(
      DeviceConfig.allowsBackendOtp(
        apiBaseUrl: 'https://backend-production-55e64.up.railway.app',
        msg91Configured: false,
        useDevOtp: false,
      ),
      isFalse,
    );
    expect(
      DeviceConfig.allowsBackendOtp(
        apiBaseUrl: 'http://localhost:8080',
        msg91Configured: false,
        useDevOtp: false,
      ),
      isTrue,
    );
    expect(
      DeviceConfig.allowsBackendOtp(
        apiBaseUrl: 'http://192.168.1.41:8080',
        msg91Configured: false,
        useDevOtp: false,
      ),
      isTrue,
    );
    expect(
      DeviceConfig.allowsBackendOtp(
        apiBaseUrl: 'https://backend-production-55e64.up.railway.app',
        msg91Configured: false,
        useDevOtp: true,
      ),
      isTrue,
    );
    expect(
      DeviceConfig.allowsBackendOtp(
        apiBaseUrl: 'https://backend-production-55e64.up.railway.app',
        msg91Configured: true,
        useDevOtp: false,
      ),
      isFalse,
    );
  });

  test('keeps non-loopback API URLs unchanged on all platforms', () {
    expect(
      DeviceConfig.resolveForPlatformTest('http://192.168.1.12:8080'),
      'http://192.168.1.12:8080',
    );
    expect(
      DeviceConfig.resolveForPlatformTest('https://api.example.com'),
      'https://api.example.com',
    );
  });
}
