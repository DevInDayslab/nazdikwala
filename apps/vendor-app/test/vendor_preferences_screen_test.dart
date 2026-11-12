import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/store/presentation/vendor_preferences_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('store menu opens Preferences screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.store,
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('store_menu_preferences')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('store_menu_preferences')));
    await tester.pumpAndSettle();

    expect(find.byType(VendorPreferencesScreen), findsOneWidget);
    expect(find.text('New order in-app pop-ups'), findsOneWidget);
    expect(find.byKey(const Key('pref_new_order_popup')), findsOneWidget);
  });
}
