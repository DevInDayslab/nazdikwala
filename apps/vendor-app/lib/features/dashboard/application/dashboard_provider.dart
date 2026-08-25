import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/dashboard_repository_impl.dart';
import '../domain/vendor_dashboard.dart';

final dashboardRepositoryProvider = Provider<DashboardRepositoryImpl>(
  (ref) => DashboardRepositoryImpl(ref.watch(apiClientProvider)),
);

final dashboardProvider = FutureProvider<VendorDashboard>((ref) async {
  if (!AppConfig.useApi) {
    return VendorDashboard.preview;
  }
  return ref.watch(dashboardRepositoryProvider).getDashboard();
});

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
  final coupon = await ref.read(dashboardRepositoryProvider).createCoupon(
        discountPercent: discountPercent,
        minOrderMinor: minOrderMinor,
      );
  ref.invalidate(vendorCouponsProvider);
  return coupon;
}
