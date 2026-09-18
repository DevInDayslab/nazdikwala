import 'package:customer_app/features/cart/data/checkout_address_format.dart';
import 'package:customer_app/features/onboarding/domain/onboarding_state.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const onboarding = OnboardingState(
    fullName: 'Saksham Kochhar',
    street: 'Uttam Nagar',
    city: 'New Delhi',
    pincode: '110059',
  );

  const home = SavedAddress(
    id: 'addr-home',
    label: 'Home',
    houseNumber: '12',
    street: 'Main Road',
    city: 'New Delhi',
    pincode: '110059',
    isDefault: true,
  );

  const work = SavedAddress(
    id: 'addr-work',
    label: 'Work',
    houseNumber: '3B',
    street: 'Office Park',
    city: 'New Delhi',
    pincode: '110018',
  );

  test('empty saved addresses does not fall back to onboarding area', () {
    expect(selectedCheckoutAddress(const []), isNull);
    expect(
      checkoutDeliveryAddressLine(
        addresses: const [],
        onboarding: onboarding,
      ),
      isEmpty,
    );
  });

  test('uses the default saved address', () {
    expect(selectedCheckoutAddress(const [work, home])?.id, 'addr-home');
    expect(
      checkoutDeliveryAddressLine(
        addresses: const [work, home],
        onboarding: onboarding,
      ),
      'Saksham Kochhar, 12, Main Road, New Delhi - 110059',
    );
  });

  test('uses the first saved address when none is default', () {
    expect(selectedCheckoutAddress(const [work])?.id, 'addr-work');
    expect(
      checkoutDeliveryAddressLine(
        addresses: const [work],
        onboarding: const OnboardingState(),
      ),
      work.fullLine,
    );
  });
}
