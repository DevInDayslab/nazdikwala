import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/catalog/presentation/catalog_screen.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mergeCatalogCategories keeps first casing and skips blanks', () {
    expect(
      mergeCatalogCategories(['Snacks', ' snacks ', ''], ['Dairy', 'SNACKS']),
      ['Snacks', 'Dairy'],
    );
  });

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders catalog header, tabs, and items', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CatalogScreen())),
    );

    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('+ Add'), findsOneWidget);
    expect(find.text('All (4)'), findsOneWidget);
    expect(find.text('Snacks'), findsOneWidget);
    expect(find.text('Dairy'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('Parle-G Biscuits'), findsOneWidget);
    expect(find.text('₹10'), findsOneWidget);
    expect(find.text('IN STOCK'), findsNWidgets(3));
    expect(find.text('OUT OF STOCK'), findsOneWidget);
    expect(find.text('Maggi 2-Minute'), findsOneWidget);
    expect(find.text('Amul Milk 500ml'), findsOneWidget);
    expect(find.text('AC Gas Refill'), findsOneWidget);
  });

  testWidgets('snacks and services tabs filter items', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CatalogScreen())),
    );

    await tester.tap(find.text('Snacks'));
    await tester.pumpAndSettle();

    expect(find.text('Parle-G Biscuits'), findsOneWidget);
    expect(find.text('Maggi 2-Minute'), findsOneWidget);
    expect(find.text('Amul Milk 500ml'), findsNothing);
    expect(find.text('AC Gas Refill'), findsNothing);

    await tester.ensureVisible(find.text('Services'));
    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();

    expect(find.text('AC Gas Refill'), findsOneWidget);
    expect(find.text('Parle-G Biscuits'), findsNothing);
    expect(find.text('Maggi 2-Minute'), findsNothing);
  });

  testWidgets('adds and deletes a custom category', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CatalogScreen())),
    );

    await tester.ensureVisible(
      find.byKey(const Key('catalog_add_category_button')),
    );
    await tester.tap(find.byKey(const Key('catalog_add_category_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('catalog_category_name_field')),
      'Beverages',
    );
    await tester.tap(find.byKey(const Key('catalog_add_category_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Beverages'), findsOneWidget);
    expect(find.text('No items in this category'), findsOneWidget);

    await tester.longPress(find.text('Beverages'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_delete_category_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Beverages'), findsNothing);
    expect(find.text('All (4)'), findsOneWidget);
    expect(find.text('Parle-G Biscuits'), findsOneWidget);
  });

  testWidgets('deleting a category keeps items in All', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CatalogScreen())),
    );

    await tester.longPress(find.text('Snacks'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_delete_category_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Snacks'), findsNothing);
    expect(find.text('Parle-G Biscuits'), findsOneWidget);
    expect(find.text('Maggi 2-Minute'), findsOneWidget);
    expect(find.text('All (4)'), findsOneWidget);
  });

  testWidgets('toggle updates stock badge', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CatalogScreen())),
    );

    expect(find.text('OUT OF STOCK'), findsOneWidget);

    await tester.tap(find.byKey(const Key('catalog_toggle_maggi')));
    await tester.pumpAndSettle();

    expect(find.text('OUT OF STOCK'), findsNothing);
    expect(find.text('IN STOCK'), findsNWidgets(4));
  });

  testWidgets('shell catalog tab shows catalog screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(initialTab: VendorNavItem.catalog),
    );

    expect(find.byType(CatalogScreen), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsOneWidget);
    expect(find.text('Parle-G Biscuits'), findsOneWidget);
    expect(find.text('+ Add'), findsOneWidget);
  });
}
