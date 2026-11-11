import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_connectivity_recovery.dart';
import '../../orders/application/vendor_order_sync.dart';
import '../../orders/domain/vendor_order_api.dart';
import '../data/dashboard_repository_impl.dart';
import '../domain/vendor_dashboard.dart';

final dashboardRepositoryProvider = Provider<DashboardRepositoryImpl>(
  (ref) => DashboardRepositoryImpl(ref.watch(apiClientProvider)),
);

class DashboardNotifier extends AsyncNotifier<VendorDashboard> {
  Future<void>? _inFlightRefresh;

  @override
  Future<VendorDashboard> build() async {
    if (!AppConfig.useApi) {
      return VendorDashboard.preview;
    }
    return ref.read(dashboardRepositoryProvider).getDashboard();
  }

  Future<void> refresh() async {
    if (_inFlightRefresh != null) {
      await _inFlightRefresh;
      return;
    }
    final pending = _doRefresh();
    _inFlightRefresh = pending;
    try {
      await pending;
    } finally {
      if (identical(_inFlightRefresh, pending)) {
        _inFlightRefresh = null;
      }
    }
  }

  Future<void> _doRefresh() async {
    if (!AppConfig.useApi) {
      state = AsyncData(VendorDashboard.preview);
      return;
    }
    await ensureApiReachable(ref);
    state = await AsyncValue.guard(
      () => ref.read(dashboardRepositoryProvider).getDashboard(),
    );
  }

  void applyFromOrders(
    VendorOrdersState orders, {
    VendorOrderApiDetail? changed,
  }) {
    final current = state.asData?.value;
    if (current == null) {
      unawaited(refresh());
      return;
    }

    DateTime? nextExpiry;
    for (final order in orders.pending) {
      final expiresAt = order.expiresAt;
      if (expiresAt == null) continue;
      if (nextExpiry == null || expiresAt.isBefore(nextExpiry)) {
        nextExpiry = expiresAt;
      }
    }

    var recent = current.recentOrders;
    if (changed != null) {
      final mapped = VendorDashboardRecentOrder.fromVendorOrder(
        changed.summary.toVendorOrder(),
      );
      if (mapped.orderId.isNotEmpty) {
        recent = [
          mapped,
          ...current.recentOrders.where(
            (order) => order.orderId != mapped.orderId,
          ),
        ].take(5).toList(growable: false);
      }
    }

    state = AsyncData(
      current.copyWith(
        pendingRequestCount: orders.pending.length,
        nextExpiryAt: nextExpiry,
        clearNextExpiryAt: nextExpiry == null,
        nextExpiryLabel: VendorDashboard.formatExpiryLabel(nextExpiry),
        recentOrders: recent,
      ),
    );
  }
}

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, VendorDashboard>(
      DashboardNotifier.new,
    );

final vendorCouponsProvider = FutureProvider<List<VendorCoupon>>((ref) async {
  if (!AppConfig.useApi) {
    return const [];
  }
  return ref.watch(dashboardRepositoryProvider).listCoupons();
});

Future<VendorCoupon> createVendorCoupon(
  WidgetRef ref, {
  required int discountPercent,
  required int minOrderMinor,
}) async {
  if (!AppConfig.useApi) {
    return VendorCoupon(
      id: 'preview-coupon',
      code: 'SAVE$discountPercent',
      discountPercent: discountPercent,
      minOrderMinor: minOrderMinor,
    );
  }
  final coupon = await ref
      .read(dashboardRepositoryProvider)
      .createCoupon(
        discountPercent: discountPercent,
        minOrderMinor: minOrderMinor,
      );
  ref.invalidate(vendorCouponsProvider);
  return coupon;
}

Future<VendorCoupon> setVendorCouponActive(
  WidgetRef ref, {
  required String couponId,
  required bool isActive,
}) async {
  if (!AppConfig.useApi) {
    return VendorCoupon(
      id: couponId,
      code: '',
      discountPercent: 0,
      minOrderMinor: 0,
      isActive: isActive,
    );
  }
  final coupon = await ref
      .read(dashboardRepositoryProvider)
      .updateCouponActive(couponId: couponId, isActive: isActive);
  ref.invalidate(vendorCouponsProvider);
  return coupon;
}

Future<void> deleteVendorCoupon(WidgetRef ref, String couponId) async {
  if (!AppConfig.useApi) return;
  await ref.read(dashboardRepositoryProvider).deleteCoupon(couponId);
  ref.invalidate(vendorCouponsProvider);
}
