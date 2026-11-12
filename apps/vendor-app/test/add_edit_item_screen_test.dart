import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/catalog/presentation/add_edit_item_screen.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('add item screen shows form sections and save', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AddEditItemScreen())),
    );

    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('Tap to upload product photo'), findsOneWidget);
    expect(find.textContaining('AI Camera or Gallery'), findsOneWidget);
    expect(find.text('BASIC DETAILS'), findsOneWidget);
    expect(find.text('PRICING & INVENTORY'), findsOneWidget);
    expect(find.text('Selling price (₹)'), findsOneWidget);
    expect(find.text('MRP (₹)'), findsOneWidget);
    expect(find.text('Item is Active'), findsOneWidget);
    expect(find.text('Save Item'), findsOneWidget);
    expect(find.text('Snacks'), findsOneWidget);
  });

  testWidgets('edit item prefills fields and saves updates', (tester) async {
    setPhoneSize(tester);
    CatalogItem? saved;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AddEditItemScreen(
            initialItem: CatalogPreviewData.items[2],
            onSave: (item) => saved = item,
          ),
        ),
      ),
    );

    expect(find.text('Edit Item'), findsOneWidget);
    expect(find.text('Amul Milk 500ml'), findsOneWidget);
    expect(find.text('Toned milk, 500ml pouch'), findsOneWidget);
    expect(find.text('Selling price (₹)'), findsOneWidget);
    expect(find.text('MRP (₹)'), findsOneWidget);
    expect(find.text('30'), findsNWidgets(2));
    expect(find.text('Dairy'), findsOneWidget);
    expect(find.text('Tap to upload product photo'), findsNothing);
    expect(find.byKey(const Key('item_photo_edit')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('item_price_field')), '28');
    await tester.pump();
    await tester.tap(find.byKey(const Key('save_item_button')));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.id, 'amul-milk');
    expect(saved!.priceLabel, '₹28');
    expect(saved!.name, 'Amul Milk 500ml');
  });

  testWidgets('catalog add opens add item screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(initialTab: VendorNavItem.catalog),
    );

    await tester.tap(find.byKey(const Key('catalog_add_button')));
    await tester.pumpAndSettle();

    expect(find.byType(AddEditItemScreen), findsOneWidget);
    expect(find.text('Add Item'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsNothing);
  });

  testWidgets('catalog item tap opens edit item screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(initialTab: VendorNavItem.catalog),
    );

    await tester.tap(find.text('Amul Milk 500ml'));
    await tester.pumpAndSettle();

    expect(find.byType(AddEditItemScreen), findsOneWidget);
    expect(find.text('Edit Item'), findsOneWidget);
    expect(find.text('Toned milk, 500ml pouch'), findsOneWidget);
  });

  testWidgets('saving new item returns to catalog with item listed', (
    tester,
  ) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(initialTab: VendorNavItem.catalog),
    );

    await tester.tap(find.byKey(const Key('catalog_add_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('item_title_field')),
      'New Tea',
    );
    await tester.enterText(find.byKey(const Key('item_price_field')), '15');
    await tester.pump();

    final saveButton = tester.widget<ElevatedButton>(
      find.byKey(const Key('save_item_button')),
    );
    expect(saveButton.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('save_item_button')));
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsNothing);
    expect(find.text('New Tea'), findsOneWidget);
    expect(find.text('₹15'), findsOneWidget);
    expect(find.text('All (5)'), findsOneWidget);
  });
}
