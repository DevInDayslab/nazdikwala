import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/catalog/application/catalog_provider.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/dashboard/application/dashboard_provider.dart';
import 'package:vendor_app/features/dashboard/domain/vendor_dashboard.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/data/shop_location_local_store.dart';
import 'package:vendor_app/features/orders/application/orders_provider.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/store/data/operating_hours_local_store.dart';
import 'package:vendor_app/features/vendor/application/vendor_profile_provider.dart';
import 'package:vendor_app/features/vendor/domain/vendor_profile.dart';

class _PreviewCatalogNotifier extends CatalogNotifier {
  @override
  Future<List<CatalogItem>> build() async => CatalogPreviewData.items;

  @override
  Future<CatalogItem> saveItem(CatalogItem item) async {
    final items = List<CatalogItem>.of(state.asData?.value ?? CatalogPreviewData.items);
    final index = items.indexWhere((entry) => entry.id == item.id);
    if (index >= 0) {
      items[index] = item;
    } else {
      items.insert(0, item);
    }
    state = AsyncData(items);
    return item;
  }
}

class _PreviewDashboardNotifier extends DashboardNotifier {
  @override
  Future<VendorDashboard> build() async => VendorDashboard.preview;
}

class _PreviewOrdersNotifier extends OrdersNotifier {
  @override
  Future<VendorOrdersState> build() async {
    return const VendorOrdersState(
      pending: VendorOrderPreviewData.pending,
      active: VendorOrderPreviewData.active,
      completed: VendorOrderPreviewData.completed,
    );
  }
}

Future<SharedPreferences> _mockVendorPrefs() async {
  SharedPreferences.setMockInitialValues({
    operatingHoursStorageKey: jsonEncode({
      'autoAvailabilityEnabled': false,
      'manualOnline': true,
      'days': <Object>[],
    }),
    shopLocationStorageKey: jsonEncode({
      'latitude': 23.2599,
      'longitude': 77.4126,
      'accuracyMeters': 12,
      'areaLabel': 'Arera Colony, Bhopal',
    }),
  });
  return SharedPreferences.getInstance();
}

/// Wraps [home] with Riverpod + mocked prefs for widget tests.
Future<void> pumpVendorMaterialApp(
  WidgetTester tester, {
  required Widget home,
}) async {
  final prefs = await _mockVendorPrefs();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        myVendorProvider.overrideWith(
          (ref) async => VendorProfile.preview(name: 'Sharma General Store'),
        ),
        catalogProvider.overrideWith(_PreviewCatalogNotifier.new),
        ordersProvider.overrideWith(_PreviewOrdersNotifier.new),
        dashboardProvider.overrideWith(_PreviewDashboardNotifier.new),
      ],
      child: MaterialApp(home: home),
    ),
  );
  await tester.pumpAndSettle();
}

/// Wraps [child] with Riverpod + mocked prefs suitable for shell tests.
///
/// Auto-availability is disabled so Online/Offline follows [manualOnline]
/// and does not depend on the wall clock.
Future<void> pumpVendorShell(
  WidgetTester tester, {
  required Widget home,
}) async {
  await pumpVendorMaterialApp(tester, home: home);
}
