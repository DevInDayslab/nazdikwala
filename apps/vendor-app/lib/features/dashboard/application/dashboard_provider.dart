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
    final previous = state;
    if (previous is AsyncData<VendorDashboard>) {
      state = AsyncLoading<VendorDashboard>().copyWithPrevious(previous);
    } else if (previous is AsyncError) {
      state = const AsyncLoading<VendorDashboard>();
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
      var summary = changed.summary;
      var itemCount = resolveVendorOrderItemCount(
        itemCount: summary.itemCount,
        itemSummaries: summary.itemSummaries,
        lineItems: changed.items,
      );
      if (itemCount == 0) {
        for (final existing in current.recentOrders) {
          if (existing.orderId == summary.id && existing.itemCount > 0) {
            itemCount = existing.itemCount;
            break;
          }
        }
      }
      if (itemCount == 0) {
        for (final order in [
          ...orders.pending,
          ...orders.active,
          ...orders.completed,
        ]) {
          if (order.id == summary.id && order.itemCount > 0) {
            itemCount = order.itemCount;
            break;
          }
        }
      }
      if (itemCount != summary.itemCount) {
        summary = summary.copyWith(itemCount: itemCount);
      }
      final mapped = VendorDashboardRecentOrder.fromVendorOrder(
        summary.toVendorOrder(),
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

class VendorCouponsNotifier extends AsyncNotifier<List<VendorCoupon>> {
  @override
  Future<List<VendorCoupon>> build() async {
    if (!AppConfig.useApi) {
      return const [];
    }
    return ref.read(dashboardRepositoryProvider).listCoupons();
  }

  Future<void> refresh() async {
    final previous = state;
    if (previous is AsyncData<List<VendorCoupon>>) {
      state = AsyncLoading<List<VendorCoupon>>().copyWithPrevious(previous);
    }
    state = await AsyncValue.guard(() async {
      if (!AppConfig.useApi) return const <VendorCoupon>[];
      return ref.read(dashboardRepositoryProvider).listCoupons();
    });
  }

  Future<VendorCoupon> createCoupon({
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
    final previous = state.asData?.value ?? const <VendorCoupon>[];
    final pending = VendorCoupon(
      id: 'pending-$discountPercent-${DateTime.now().millisecondsSinceEpoch}',
      code: 'SAVE$discountPercent',
      discountPercent: discountPercent,
      minOrderMinor: minOrderMinor,
    );
    state = AsyncData([pending, ...previous]);
    try {
      final saved = await ref.read(dashboardRepositoryProvider).createCoupon(
            discountPercent: discountPercent,
            minOrderMinor: minOrderMinor,
          );
      state = AsyncData([
        saved,
        ...previous.where((coupon) => coupon.id != pending.id),
      ]);
      return saved;
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<VendorCoupon> setActive({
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
    final previous = state.asData?.value;
    if (previous == null) {
      return ref.read(dashboardRepositoryProvider).updateCouponActive(
            couponId: couponId,
            isActive: isActive,
          );
    }
    state = AsyncData([
      for (final coupon in previous)
        if (coupon.id == couponId)
          VendorCoupon(
            id: coupon.id,
            code: coupon.code,
            discountPercent: coupon.discountPercent,
            minOrderMinor: coupon.minOrderMinor,
            isActive: isActive,
          )
        else
          coupon,
    ]);
    try {
      final saved = await ref.read(dashboardRepositoryProvider).updateCouponActive(
            couponId: couponId,
            isActive: isActive,
          );
      state = AsyncData([
        for (final coupon in previous)
          coupon.id == couponId ? saved : coupon,
      ]);
      return saved;
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> deleteCoupon(String couponId) async {
    if (!AppConfig.useApi) return;
    final previous = state.asData?.value;
    if (previous == null) {
      await ref.read(dashboardRepositoryProvider).deleteCoupon(couponId);
      await refresh();
      return;
    }
    state = AsyncData(
      previous.where((coupon) => coupon.id != couponId).toList(growable: false),
    );
    try {
      await ref.read(dashboardRepositoryProvider).deleteCoupon(couponId);
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final vendorCouponsProvider =
    AsyncNotifierProvider<VendorCouponsNotifier, List<VendorCoupon>>(
  VendorCouponsNotifier.new,
);

Future<VendorCoupon> createVendorCoupon(
  WidgetRef ref, {
  required int discountPercent,
  required int minOrderMinor,
}) {
  return ref.read(vendorCouponsProvider.notifier).createCoupon(
        discountPercent: discountPercent,
        minOrderMinor: minOrderMinor,
      );
}

Future<VendorCoupon> setVendorCouponActive(
  WidgetRef ref, {
  required String couponId,
  required bool isActive,
}) {
  return ref.read(vendorCouponsProvider.notifier).setActive(
        couponId: couponId,
        isActive: isActive,
      );
}

Future<void> deleteVendorCoupon(WidgetRef ref, String couponId) {
  return ref.read(vendorCouponsProvider.notifier).deleteCoupon(couponId);
}
