import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/onboarding/application/vendor_onboarding_provider.dart';
import 'package:vendor_app/features/onboarding/application/vendor_onboarding_submit.dart';
import 'package:vendor_app/features/onboarding/domain/shop_location.dart';

void main() {
  const location = ShopLocation(
    latitude: 23.25,
    longitude: 77.41,
    accuracyMeters: 10,
    areaLabel: 'Bhopal',
  );

  test('create payload includes optional UPI QR URL', () {
    final payload = buildVendorCreatePayload(
      draft: const VendorOnboardingDraft(
        shopName: 'QR Shop',
        upiId: 'shop@upi',
      ),
      location: location,
      upiQrUrl: '/v1/media/abc/content',
    );

    expect(payload['upiId'], 'shop@upi');
    expect(payload['upiQrUrl'], '/v1/media/abc/content');
  });

  test('create payload omits QR when the vendor skipped it', () {
    final payload = buildVendorCreatePayload(
      draft: const VendorOnboardingDraft(
        shopName: 'QR Shop',
        upiId: 'shop@upi',
      ),
      location: location,
    );

    expect(payload.containsKey('upiQrUrl'), isFalse);
  });
}
