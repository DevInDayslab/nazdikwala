import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/core/config/app_config.dart';
import 'package:vendor_app/core/config/device_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('plain flutter run without MSG91 uses backend OTP', () {
    expect(AppConfig.useDevOtp, isFalse);
    expect(DeviceConfig.useMsg91Widget, isFalse);
  });
}
