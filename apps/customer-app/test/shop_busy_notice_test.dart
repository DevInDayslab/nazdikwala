import 'package:customer_app/core/copy/shop_operational_copy.dart';
import 'package:customer_app/features/discovery/data/discovery_models.dart';
import 'package:customer_app/features/discovery/data/vendor_ui_mapper.dart';
import 'package:customer_app/features/shops/presentation/widgets/shop_busy_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  test('DiscoveryVendor maps BUSY operational status to shop', () {
    final vendor = DiscoveryVendor.fromJson({
      'id': 'v1',
      'name': 'Test Shop',
      'isOpen': true,
      'operationalStatus': 'BUSY',
    });
    final shop = VendorUiMapper.toShopItem(vendor);

    expect(shop.isBusy, isTrue);
    expect(shop.statusLabel, 'Busy • high demand');
  });

  test('vendorOperationalStatusIsBusy is case-insensitive', () {
    expect(vendorOperationalStatusIsBusy('BUSY'), isTrue);
    expect(vendorOperationalStatusIsBusy('busy'), isTrue);
    expect(vendorOperationalStatusIsBusy('OPEN'), isFalse);
  });

  testWidgets('ShopHighDemandNotice shows customer copy', (tester) async {
    await pumpCustomerMaterialApp(
      tester,
      home: const Scaffold(body: ShopHighDemandNotice()),
    );

    expect(find.text(shopBusyCustomerNotice), findsOneWidget);
  });
}
