import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/catalog/application/catalog_provider.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/dashboard/application/dashboard_provider.dart';
import 'package:vendor_app/features/dashboard/domain/vendor_dashboard.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/orders/application/orders_provider.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/vendor/application/vendor_profile_provider.dart';
import 'package:vendor_app/features/vendor/domain/vendor_profile.dart';
import 'package:vendor_app/vendor_app.dart';

class _PreviewCatalogNotifier extends CatalogNotifier {
  @override
  Future<List<CatalogItem>> build() async => CatalogPreviewData.items;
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

void main() {
  testWidgets('verified vendor opens dashboard', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'auth_access_token': 'test-access-token',
      'auth_refresh_token': 'test-refresh-token',
    });
    final prefs = await SharedPreferences.getInstance();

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
        child: const VendorApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsOneWidget);
    expect(find.text('Store'), findsWidgets);
  });

  testWidgets('unverified vendor stays on waiting screen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'auth_access_token': 'test-access-token',
      'auth_refresh_token': 'test-refresh-token',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          myVendorProvider.overrideWith(
            (ref) async => VendorProfile.preview(
              name: 'Pending Shop',
              isVerified: false,
            ),
          ),
          catalogProvider.overrideWith(_PreviewCatalogNotifier.new),
          ordersProvider.overrideWith(_PreviewOrdersNotifier.new),
          dashboardProvider.overrideWith(_PreviewDashboardNotifier.new),
        ],
        child: const VendorApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Submitted for review'), findsOneWidget);
    expect(find.text('Check status'), findsOneWidget);
    expect(find.text('Store'), findsNothing);
  });

  testWidgets('shows auth screen when logged out', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const VendorApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Send OTP'), findsOneWidget);
  });
}
