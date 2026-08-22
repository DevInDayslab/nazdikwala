import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/home/data/location_picker_mock_data.dart';
import 'package:customer_app/features/home/presentation/location_picker_sheet.dart';
import 'package:customer_app/features/home/presentation/widgets/home_header.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const homeAddress = SavedAddress(
    id: 'addr-home',
    label: 'Home',
    houseNumber: '42',
    street: 'MP Nagar Zone 2',
    city: 'Bhopal',
    pincode: '462011',
    isDefault: true,
  );
  const workAddress = SavedAddress(
    id: 'addr-work',
    label: 'Work',
    houseNumber: 'Office 3B',
    street: 'Arera Colony',
    city: 'Bhopal',
    pincode: '462016',
  );

  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<SharedPreferences> prefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  Future<ProviderContainer> pumpLocationHome(
    WidgetTester tester,
    SharedPreferences sharedPrefs,
  ) async {
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(sharedPrefs)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return Scaffold(
                body: HomeTopBar(
                  onLocationTap: () => showLocationPickerSheet(context),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  test('location picker filters saved addresses and localities', () {
    final matches = LocationPickerMockData.filterAddresses([
      homeAddress,
      workAddress,
    ], 'arera');
    expect(matches, hasLength(1));
    expect(matches.single.label, 'Work');

    final localities = LocationPickerMockData.filterLocalities('mall');
    expect(localities, hasLength(1));
    expect(localities.single.name, 'DB Mall');
  });

  testWidgets('home location icon opens the location picker sheet', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpLocationHome(tester, await prefs());

    await tester.tap(find.byKey(const Key('home-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Start typing your location'), findsOneWidget);
    expect(find.text('Auto-detect current location'), findsOneWidget);
    expect(find.text('SAVED ADDRESSES'), findsOneWidget);
    expect(find.text('POPULAR LOCALITIES'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('MP Nagar, Bhopal'), findsOneWidget);
  });

  testWidgets('selecting a saved address updates the current location', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final container = await pumpLocationHome(tester, await prefs());

    await tester.tap(find.byKey(const Key('home-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Work'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final location = container.read(onboardingProvider);
    expect(location.addressLabel, 'Work');
    expect(location.street, 'Arera Colony');
    expect(location.city, 'Bhopal');
    expect(
      container
          .read(profileProvider)
          .addresses
          .firstWhere((address) => address.id == 'addr-work')
          .isDefault,
      isTrue,
    );
  });
}
