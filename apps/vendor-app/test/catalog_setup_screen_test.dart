import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/onboarding/application/platform_categories_provider.dart';
import 'package:vendor_app/features/onboarding/application/vendor_onboarding_provider.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/domain/catalog_product.dart';
import 'package:vendor_app/features/onboarding/domain/vendor_business_category.dart';
import 'package:vendor_app/features/onboarding/presentation/business_category_screen.dart';
import 'package:vendor_app/features/onboarding/presentation/catalog_setup_screen.dart';

const _groceryCatalog = CategoryCatalog(
  filters: ['All', 'Dairy', 'Snacks', 'Staples'],
  searchHint: 'Search your items',
  isService: false,
  products: [
    CatalogProduct(
      id: 'amul-milk-500',
      name: 'Amul Milk 500ml',
      mrpRupees: 30,
      filterId: 'Dairy',
    ),
    CatalogProduct(
      id: 'parle-g-100',
      name: 'Parle-G 100g',
      mrpRupees: 10,
      filterId: 'Snacks',
    ),
    CatalogProduct(
      id: 'maggi-2min',
      name: 'Maggi 2-Min',
      mrpRupees: 14,
      filterId: 'Snacks',
    ),
    CatalogProduct(
      id: 'tata-salt-1kg',
      name: 'Tata Salt 1kg',
      mrpRupees: 28,
      filterId: 'Staples',
    ),
  ],
);

const _plumberCatalog = CategoryCatalog(
  filters: ['All'],
  searchHint: 'Search service',
  isService: true,
  products: [
    CatalogProduct(
      id: 'tap-repair',
      name: 'Tap repair',
      mrpRupees: 150,
      filterId: 'All',
    ),
  ],
);

const _foodCatalog = CategoryCatalog(
  filters: ['All'],
  searchHint: 'Search menu item',
  isService: false,
  products: [
    CatalogProduct(
      id: 'thali',
      name: 'Thali',
      mrpRupees: 120,
      filterId: 'All',
    ),
    CatalogProduct(
      id: 'paneer',
      name: 'Paneer',
      mrpRupees: 160,
      filterId: 'All',
    ),
  ],
);

const _testCategories = [
  VendorBusinessCategory(
    id: 'grocery-kirana',
    label: 'Grocery & Kirana',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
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

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      80,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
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
        platformCategoriesProvider.overrideWith((ref) async => _testCategories),
      ],
      child: MaterialApp(home: child),
    );
  }

  test('onboarding item sends distinct selling price and MRP', () {
    const item = OnboardingCatalogItem(
      name: 'Amul Milk 500ml',
      priceRupees: 25,
      mrpRupees: 30,
    );

    expect(item.toProductCreateBody(), {
      'name': 'Amul Milk 500ml',
      'priceMinor': 2500,
      'mrpMinor': 3000,
      'isAvailable': true,
    });
  });

  test('onboarding master pick includes masterProductId', () {
    const item = OnboardingCatalogItem(
      name: 'Amul Milk 500ml',
      priceRupees: 25,
      mrpRupees: 30,
      masterProductId: 'master-1',
      sectionName: 'Dairy',
      quantityLabel: '500 ml',
    );

    expect(item.toProductCreateBody(), {
      'name': 'Amul Milk 500ml',
      'priceMinor': 2500,
      'mrpMinor': 3000,
      'isAvailable': true,
      'masterProductId': 'master-1',
      'sectionName': 'Dairy',
      'quantityLabel': '500 ml',
    });
  });

  test('onboarding service body omits MRP', () {
    const item = OnboardingCatalogItem(
      name: 'Tap repair',
      priceRupees: 150,
      isService: true,
      masterProductId: 'master-svc',
      sectionName: 'Plumbing',
    );

    expect(item.toServiceCreateBody(), {
      'name': 'Tap repair',
      'priceMinor': 15000,
      'isAvailable': true,
      'masterProductId': 'master-svc',
      'sectionName': 'Plumbing',
    });
  });

  testWidgets('retail catalog shows Billing Baba and master products',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          initialCatalog: _groceryCatalog,
        ),
      ),
    );

    expect(find.text('Step 4 of 6'), findsOneWidget);
    expect(find.text('RETAIL & KIRANA'), findsOneWidget);
    expect(find.text('Set up your catalog'), findsOneWidget);
    expect(
      find.text(
        'Add products to your catalog so you can start billing faster.',
      ),
      findsOneWidget,
    );
    expect(find.text('Billing Baba POS'), findsOneWidget);
    expect(find.text('Search your items'), findsOneWidget);
    expect(find.text('Amul Milk 500ml'), findsOneWidget);
    expect(find.text('Selling Price'), findsWidgets);
    expect(find.text('₹30'), findsNWidgets(2));
    expect(find.text("Can't find a product?"), findsOneWidget);
    expect(
      find.text('Add it with a photo, MRP, and selling price.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('missing_product_banner')), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('retail selling price defaults to MRP and can be lowered',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          initialCatalog: _groceryCatalog,
        ),
      ),
    );

    expect(find.text('₹30'), findsNWidgets(2));

    await reveal(tester, find.byKey(const Key('selling_minus_amul-milk-500')));
    await tester.tap(find.byKey(const Key('selling_minus_amul-milk-500')));
    await tester.pumpAndSettle();

    expect(find.text('₹30'), findsOneWidget);
    expect(find.text('₹29'), findsOneWidget);

    await tester.tap(find.byKey(const Key('selling_plus_amul-milk-500')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('selling_plus_amul-milk-500')));
    await tester.pumpAndSettle();

    expect(find.text('₹30'), findsNWidgets(2));
    expect(find.text('₹31'), findsNothing);
  });

  testWidgets('retail missing-product banner opens request form',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          initialCatalog: _groceryCatalog,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('missing_product_banner')));
    await tester.pumpAndSettle();

    expect(find.text('Add a product'), findsOneWidget);
    expect(find.text('PRODUCT NAME'), findsOneWidget);
    expect(find.text('MRP'), findsWidgets);
    expect(find.text('SELLING PRICE'), findsWidgets);
    expect(find.text('DESCRIPTION'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);
  });

  testWidgets('services catalog shows fixed-price cards and add form',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.services,
          categoryId: 'plumbers',
          initialCatalog: _plumberCatalog,
        ),
      ),
    );

    expect(find.text('URBAN SERVICES'), findsOneWidget);
    expect(find.text('Billing Baba POS'), findsNothing);
    expect(find.text('Tap repair'), findsOneWidget);
    expect(find.text('Fixed price service'), findsWidgets);
    expect(find.text('Selling Price'), findsWidgets);
    expect(find.text('₹150'), findsNWidgets(2));
    expect(find.text('SERVICE NAME'), findsOneWidget);
    expect(find.text('+ Add Another Service'), findsOneWidget);
  });

  testWidgets('food catalog shows menu hack list and booking toggle',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.food,
          categoryId: 'restaurant-food',
          initialCatalog: _foodCatalog,
        ),
      ),
    );

    expect(find.text('FOOD & DINING'), findsOneWidget);
    expect(find.text('The Menu Hack'), findsOneWidget);
    expect(find.text('Upload Menu Photo'), findsOneWidget);
    expect(find.text('Thali'), findsOneWidget);
    expect(find.text('Paneer'), findsOneWidget);
    expect(find.text('Selling Price'), findsWidgets);
    expect(find.text('Add item'), findsWidgets);
    expect(find.text('Advance Table Booking'), findsOneWidget);
    expect(find.text('Billing Baba POS'), findsNothing);
  });

  testWidgets('search and category filter narrow the product list',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          initialCatalog: _groceryCatalog,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Amul');
    await tester.pumpAndSettle();

    expect(find.text('Amul Milk 500ml'), findsOneWidget);
    expect(find.text('Parle-G 100g'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dairy'));
    await tester.pumpAndSettle();

    expect(find.text('Amul Milk 500ml'), findsOneWidget);
    expect(find.text('Tata Salt 1kg'), findsNothing);
  });

  testWidgets('add toggles product selection state',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          initialCatalog: _groceryCatalog,
        ),
      ),
    );

    expect(find.text('Add'), findsNWidgets(4));
    expect(find.text('Added'), findsNothing);

    await reveal(tester, find.text('Add').first);
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();

    expect(find.text('Added'), findsOneWidget);
    expect(find.text('Add'), findsNWidgets(3));
  });

  testWidgets('category next opens matching catalog and back returns',
      (WidgetTester tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const BusinessCategoryScreen()));

    await tester.tap(find.text('Retail & Kirana'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grocery & Kirana'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Set up your catalog'), findsOneWidget);
    expect(find.text('RETAIL & KIRANA'), findsOneWidget);
    expect(find.text('What do you sell?'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('What do you sell?'), findsOneWidget);
    expect(find.text('Set up your catalog'), findsNothing);
  });

  testWidgets('add category dialog survives pop animation', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const CatalogSetupScreen(
          vertical: BusinessCategory.retail,
          categoryId: 'grocery-kirana',
          initialCatalog: _groceryCatalog,
        ),
      ),
    );

    await reveal(tester, find.widgetWithText(OutlinedButton, 'Add category'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Add category'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('catalog_setup_category_name_field')),
      'Breakfast',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Breakfast'), findsOneWidget);
  });
}
