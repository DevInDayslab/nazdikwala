import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/home/presentation/home_address.dart';
import 'package:customer_app/features/home/presentation/widgets/home_header.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:customer_app/features/onboarding/domain/onboarding_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('name and address line come from the saved place', () {
    const saved = OnboardingState(
      addressLabel: 'Home',
      houseNumber: 'RC 228',
      street: 'Subhash Park',
      city: 'Noida',
      pincode: '201309',
    );
    expect(homeLocationName(saved), 'Home');
    expect(homeAddressLine(saved), 'RC 228, Subhash Park, Noida, 201309');

    const cityOnly = OnboardingState(city: 'Bhopal');
    expect(homeLocationName(cityOnly), 'Bhopal');
    expect(homeAddressLine(cityOnly), 'Bhopal');

    const area = OnboardingState(
      street: 'Indrapuri',
      addressLabel: 'Indrapuri',
    );
    expect(homeAddressLine(area), 'Indrapuri');

    expect(homeLocationName(const OnboardingState()), 'Choose location');
    expect(homeAddressLine(const OnboardingState()), '');
  });

  testWidgets('a very long address stays on one line in the header', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return const Scaffold(body: HomeTopBar());
            },
          ),
        ),
      ),
    );
    final street = 'Very Long Street Name ' * 6;
    container
        .read(onboardingProvider.notifier)
        .setAddress(street: street, city: 'Noida', addressLabel: 'Home');
    await tester.pump();

    final line = tester.widget<Text>(find.textContaining('Very Long'));
    expect(line.maxLines, 1);
    expect(line.data, isNot(contains(', ,')));
    expect(tester.takeException(), isNull);

    // Unmount and let the header's background timers finish.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });
}
