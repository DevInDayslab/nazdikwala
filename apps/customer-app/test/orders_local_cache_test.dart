import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:customer_app/features/orders/application/orders_provider.dart';
import 'package:customer_app/features/orders/data/orders_local_store.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('ordersProvider hydrates active orders from local cache', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const userId = 'user-orders-cache';
    await OrdersLocalStore(prefs).save(
      userId,
      activeOrders: [
        ActiveOrder(
          id: 'order-1',
          orderNumber: 'NW-1001',
          productName: 'Fresh Mart',
          sellerName: 'Fresh Mart',
          imageColor: const Color(0xFF065F46),
          placeholderIcon: LucideIcons.package,
          currentStage: OrderStage.confirmed,
          activityType: OrderActivityType.delivery,
          locality: 'Near you',
          totalAmount: 420,
          placedAt: DateTime(2026, 11, 12),
          statusLabel: 'Packing your order',
          showDetailedTracking: true,
          shopId: 'vendor-1',
        ),
      ],
      pastOrders: const [],
      reviews: const {},
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        onboardingProvider.overrideWith(_AuthenticatedOnboarding.new),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(ordersProvider).activeOrders, hasLength(1));
    expect(container.read(ordersProvider).activeOrders.first.id, 'order-1');
  });
}

class _AuthenticatedOnboarding extends OnboardingNotifier {
  @override
  OnboardingState build() => const OnboardingState(isAuthenticated: true);
}
