import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/core/theme/app_colors.dart';
import 'package:vendor_app/features/onboarding/application/platform_categories_provider.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/domain/vendor_business_category.dart';
import 'package:vendor_app/features/onboarding/presentation/business_category_screen.dart';
import 'package:vendor_app/features/onboarding/presentation/shop_setup_screen.dart';

const _testCategories = [
  VendorBusinessCategory(
    id: 'grocery-kirana',
    label: 'Grocery & Kirana',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'pharmacy-chemist',
    label: 'Pharmacy & Chemist',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'electronics-mobiles',
    label: 'Electronics & Mobiles',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'bakery-sweets',
    label: 'Bakery & Sweets',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.food,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'restaurant-food',
    label: 'Restaurant & Food',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.food,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'cafe-beverages',
    label: 'Cafe & Beverages',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.food,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'plumbers',
    label: 'Plumbers',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'electricians',
    label: 'Electricians',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'salons-grooming',
    label: 'Salons & Grooming',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.store,
  ),
  VendorBusinessCategory(
    id: 'maid-labour',
    label: 'Maid & Labour',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.store,
  ),
];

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

  Future<Widget> wrap(
    Widget child, {
    bool withCategories = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceLocationServiceProvider.overrideWithValue(
          _FakeDeviceLocationService(),
        ),
        if (withCategories)
          platformCategoriesProvider.overrideWith(
            (ref) async => _testCategories,
          ),
      ],
      child: MaterialApp(home: child),
    );
  }

  test('groups food and service slugs for onboarding cards', () {
    expect(
      VendorBusinessCategories.verticalFor(
        slug: 'bakery-sweets',
        kind: VendorCategoryKind.shop,
      ),
      BusinessCategory.food,
    );
    expect(
      VendorBusinessCategories.verticalFor(
        slug: 'grocery-kirana',
        kind: VendorCategoryKind.shop,
      ),
      BusinessCategory.retail,
    );
    expect(
      VendorBusinessCategories.verticalFor(
        slug: 'maid-labour',
        kind: VendorCategoryKind.serviceProvider,
      ),
      BusinessCategory.services,
    );
  });

  testWidgets('category screen starts with nothing selected',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const BusinessCategoryScreen()));

    expect(find.text('What do you sell?'), findsOneWidget);
    expect(find.text('Step 3 of 6'), findsOneWidget);
    expect(find.text('Retail & Kirana'), findsOneWidget);
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('Urban Services'), findsOneWidget);
    expect(find.text('SELECT TYPE'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    final next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNull);
  });

  testWidgets('selecting food shows subtypes, FSSAI, and brand orange check',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const BusinessCategoryScreen()));

    await tester.tap(find.text('Food & Dining'));
    await tester.pumpAndSettle();

    expect(find.text('SELECT TYPE'), findsOneWidget);
    expect(find.text('Bakery & Sweets'), findsOneWidget);
    expect(find.text('Restaurant & Food'), findsOneWidget);
    expect(find.text('Cafe & Beverages'), findsOneWidget);
    expect(find.text('FSSAI LICENSE NUMBER'), findsOneWidget);
    expect(find.text('12345678901234'), findsOneWidget);

    final fssaiField = tester.widget<TextField>(
      find.byKey(const Key('fssai_license_field')),
    );
    expect(fssaiField.controller?.text, isEmpty);
    expect(fssaiField.decoration?.hintText, '12345678901234');

    final check = tester.widget<Container>(
      find
          .ancestor(
            of: find.byIcon(Icons.check_rounded),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = check.decoration! as BoxDecoration;
    expect(decoration.color, AppColors.brandOrange);

    await tester.tap(find.text('Cafe & Beverages'));
    await tester.pumpAndSettle();

    var next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('fssai_license_field')),
      '12345678901234',
    );
    await tester.pump();

    next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNotNull);
  });

  testWidgets('selecting retail shows shop subtypes and requires a type',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const BusinessCategoryScreen()));

    await tester.tap(find.text('Retail & Kirana'));
    await tester.pumpAndSettle();

    expect(find.text('FSSAI LICENSE NUMBER'), findsNothing);
    expect(find.text('Grocery & Kirana'), findsOneWidget);
    expect(find.text('Pharmacy & Chemist'), findsOneWidget);
    expect(find.text('Electronics & Mobiles'), findsOneWidget);

    var next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNull);

    await tester.tap(find.text('Grocery & Kirana'));
    await tester.pumpAndSettle();

    next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNotNull);
  });

  testWidgets('selecting services shows official service subtypes',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const BusinessCategoryScreen()));

    await tester.tap(find.text('Urban Services'));
    await tester.pumpAndSettle();

    expect(find.text('Plumbers'), findsOneWidget);
    expect(find.text('Electricians'), findsOneWidget);
    expect(find.text('Salons & Grooming'), findsOneWidget);
    expect(find.text('Maid & Labour'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('FSSAI LICENSE NUMBER'), findsNothing);
  });

  testWidgets('other type shows custom field and requires text',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const BusinessCategoryScreen()));

    await tester.tap(find.text('Food & Dining'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();

    expect(find.text('CUSTOM TYPE'), findsOneWidget);
    expect(find.text('e.g. Hardware store'), findsOneWidget);

    var next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'Cloud kitchen');
    await tester.pump();

    next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('fssai_license_field')),
      '12345678901234',
    );
    await tester.pump();

    next = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(next.onPressed, isNotNull);
  });

  testWidgets('shop setup next opens store banner',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const ShopSetupScreen(), withCategories: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('store_name_field')),
      'Sharma General Store',
    );
    await tester.pump();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Add your store banner'), findsOneWidget);
    expect(find.text('Tell us about your shop'), findsNothing);
    expect(find.text('Skip'), findsNothing);

    final next = tester.widget<ElevatedButton>(
      find.byKey(const Key('store_banner_next')),
    );
    expect(next.onPressed, isNull);
  });
}
