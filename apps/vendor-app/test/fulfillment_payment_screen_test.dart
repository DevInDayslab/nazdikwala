import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/domain/fulfillment_onboarding_config.dart';
import 'package:vendor_app/features/onboarding/domain/vendor_business_category.dart';
import 'package:vendor_app/features/onboarding/presentation/catalog_setup_screen.dart';
import 'package:vendor_app/features/onboarding/presentation/fulfillment_payment_screen.dart';

class _FakeDeviceLocationService implements DeviceLocationService {
  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<LocationPermissionOutcome> requestPermission() async =>
      LocationPermissionOutcome.granted;

  @override
  Future<DevicePosition> getCurrentPosition() async {
    return const DevicePosition(
      latitude: 23.2332,
      longitude: 77.4343,
      accuracyMeters: 12,
    );
  }

  @override
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    return 'MP Nagar Zone 2, Bhopal';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<Widget> wrap(Widget child) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceLocationServiceProvider.overrideWithValue(
          _FakeDeviceLocationService(),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  test('plumber defaults to visit customer with travel fee', () {
    final config = FulfillmentOnboardingConfig.forCategory(
      vertical: BusinessCategory.services,
      categoryId: 'plumbers',
    );

    expect(config.isService, isTrue);
    expect(config.modeSectionLabel, 'SERVICE LOCATION');
    expect(config.defaultMode, OperatingModeOption.primary);
    expect(config.launchCtaLabel, 'Start Accepting Bookings');
    expect(config.showsFeeFor(OperatingModeOption.primary), isTrue);
    expect(config.showsFeeFor(OperatingModeOption.secondary), isFalse);
  });

  test('salon defaults to workshop / office without travel fee', () {
    final config = FulfillmentOnboardingConfig.forCategory(
      vertical: BusinessCategory.services,
      categoryId: 'salons-grooming',
    );

    expect(config.isService, isTrue);
    expect(config.defaultMode, OperatingModeOption.secondary);
    expect(config.showsFeeFor(config.defaultMode), isFalse);
  });

  test('grocery uses delivery mode and store launch CTA', () {
    final config = FulfillmentOnboardingConfig.forCategory(
      vertical: BusinessCategory.retail,
      categoryId: 'grocery-kirana',
    );

    expect(config.isService, isFalse);
    expect(config.modeSectionLabel, 'DELIVERY MODE');
    expect(config.primaryModeLabel, 'Deliver via my staff');
    expect(config.launchCtaLabel, 'Launch My Store');
  });

  test('delivery fee allows 0 and caps at 500', () {
    expect(isValidVendorFeeRupees(''), isFalse);
    expect(isValidVendorFeeRupees('0'), isTrue);
    expect(isValidVendorFeeRupees('20'), isTrue);
    expect(isValidVendorFeeRupees('500'), isTrue);
    expect(isValidVendorFeeRupees('501'), isFalse);
  });

  testWidgets('plumber step 5 shows service location and continues with Next',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.services,
          categoryId: 'plumbers',
        ),
      ),
    );

    expect(find.text('Step 5 of 6'), findsOneWidget);
    expect(find.text('How do you want to operate?'), findsOneWidget);
    expect(find.text('SERVICE LOCATION'), findsOneWidget);
    expect(find.text('Visit Customer Location'), findsOneWidget);
    expect(find.text('At my Workshop / Office'), findsOneWidget);
    expect(find.text('Visiting / Travel Charge (₹)'), findsOneWidget);
    expect(find.text('PAYMENT SETUP — 0% COMMISSION'), findsOneWidget);
    expect(find.text('UPI QR (optional)'), findsOneWidget);
    expect(find.text('Upload your UPI QR'), findsOneWidget);
    expect(find.text('UPI ID format looks right'), findsNothing);
    expect(find.text('shopname@okaxis'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('DELIVERY MODE'), findsNothing);
    expect(find.text('Launch My Store'), findsNothing);
    expect(find.text('Start Accepting Bookings'), findsNothing);

    final feeField = tester.widget<TextField>(
      find.byKey(const Key('fulfillment_fee_field')),
    );
    expect(feeField.controller?.text, isEmpty);
    expect(feeField.decoration?.hintText, '0');
    expect(find.text('Required · enter 0 for free · max ₹500'), findsOneWidget);
  });

  testWidgets('grocery step 5 shows delivery charge and Next',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
        ),
      ),
    );

    expect(find.text('Step 5 of 6'), findsOneWidget);
    expect(find.text('DELIVERY MODE'), findsOneWidget);
    expect(find.text('Deliver via my staff'), findsOneWidget);
    expect(find.text('Self-Pickup Only'), findsOneWidget);
    expect(find.text('Delivery Charge per order (₹)'), findsOneWidget);
    expect(find.text('Required · enter 0 for free · max ₹500'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Launch My Store'), findsNothing);
    expect(find.text('SERVICE LOCATION'), findsNothing);
  });

  testWidgets('self-pickup hides delivery charge field',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
        ),
      ),
    );

    expect(find.text('Delivery Charge per order (₹)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('operating_mode_secondary')));
    await tester.pumpAndSettle();

    expect(find.text('Delivery Charge per order (₹)'), findsNothing);
  });

  testWidgets('salon defaults to workshop and hides travel charge',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.services,
          categoryId: 'salons-grooming',
        ),
      ),
    );

    expect(find.text('Visiting / Travel Charge (₹)'), findsNothing);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.byKey(const Key('operating_mode_primary')));
    await tester.pumpAndSettle();

    expect(find.text('Visiting / Travel Charge (₹)'), findsOneWidget);
  });

  testWidgets('catalog continue opens fulfillment payment for plumber',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.services,
          categoryId: 'plumbers',
        ),
      ),
    );

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('How do you want to operate?'), findsOneWidget);
    expect(find.text('SERVICE LOCATION'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Set up your catalog'), findsOneWidget);
    expect(find.text('How do you want to operate?'), findsNothing);
  });

  testWidgets('fulfillment Next opens store timings with launch CTA',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          shopName: 'Sharma General Store',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('upi_id_field')),
      'sharmastore@upi',
    );
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('When are you open?'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('fulfillment_fee_field')),
      '0',
    );
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('When are you open?'), findsOneWidget);
    expect(find.text('Step 6 of 6'), findsOneWidget);
    expect(find.text('Launch My Store'), findsOneWidget);
  });

  testWidgets('delivery fee field rejects values above 500',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('fulfillment_fee_field')),
      '501',
    );
    await tester.pump();

    final feeField = tester.widget<TextField>(
      find.byKey(const Key('fulfillment_fee_field')),
    );
    final text = feeField.controller!.text;
    expect(text, isNot('501'));
    if (text.isNotEmpty) {
      expect(int.parse(text), lessThanOrEqualTo(kMaxVendorFeeRupees));
    }
  });

  testWidgets('self-pickup continues without a delivery charge',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const FulfillmentPaymentScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('operating_mode_secondary')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('upi_id_field')),
      'sharmastore@upi',
    );
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('When are you open?'), findsOneWidget);
  });
}
