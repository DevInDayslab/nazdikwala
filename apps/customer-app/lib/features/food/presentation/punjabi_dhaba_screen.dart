import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../shops/presentation/shop_detail_screen.dart';

/// Seed Nazdikwala ID for Punjabi Dhaba (see backend seed).
const _punjabiDhabaCode = 'NW-PD-4412';

const foodDiscoveryParams = DiscoveryQueryParams(
  category: 'restaurant-food',
  vendorKind: 'SHOP',
  radiusMeters: 50000,
  limit: 20,
);

class PunjabiDhabaScreen extends ConsumerStatefulWidget {
  const PunjabiDhabaScreen({
    super.key,
    this.restaurantId = _punjabiDhabaCode,
  });

  final String restaurantId;

  @override
  ConsumerState<PunjabiDhabaScreen> createState() => _PunjabiDhabaScreenState();
}

class _PunjabiDhabaScreenState extends ConsumerState<PunjabiDhabaScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  @override
  Widget build(BuildContext context) {
    final foodAsync = ref.watch(discoveryResultProvider(foodDiscoveryParams));
    final restaurantAsync = ref.watch(
      vendorDetailProvider(widget.restaurantId),
    );

    return foodAsync.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _FoodErrorScaffold(
        message: error.toString(),
        onRetry: () {
          ref.invalidate(discoveryResultProvider(foodDiscoveryParams));
          ref.invalidate(vendorDetailProvider(widget.restaurantId));
        },
      ),
      data: (result) {
        final vendors = result.vendors;
        if (vendors.isEmpty) {
          return restaurantAsync.when(
            skipLoadingOnReload: true,
            loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => _FoodErrorScaffold(
              message: 'No food shops nearby yet.\n$error',
              onRetry: () {
                ref.invalidate(discoveryResultProvider(foodDiscoveryParams));
                ref.invalidate(vendorDetailProvider(widget.restaurantId));
              },
              onBrowseShops: () => context.go(
                '${AppRoutes.shopsNearYou}?category=restaurant-food',
              ),
            ),
            data: (vendor) => ShopDetailScreen(shopId: vendor.id),
          );
        }

        if (vendors.length == 1) {
          return ShopDetailScreen(shopId: vendors.first.id);
        }

        final preferred = vendors.where(
          (vendor) =>
              vendor.nazdikwalaId == _punjabiDhabaCode ||
              vendor.name.toLowerCase().contains('punjabi'),
        );
        final shopId = preferred.isNotEmpty
            ? preferred.first.id
            : vendors.first.id;

        return ShopDetailScreen(shopId: shopId);
      },
    );
  }
}

class _FoodErrorScaffold extends StatelessWidget {
  const _FoodErrorScaffold({
    required this.message,
    required this.onRetry,
    this.onBrowseShops,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onBrowseShops;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(r.rw(24)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    color: AppColors.textSecondary,
                  ),
                ),
                VGapPx(16),
                FilledButton(onPressed: onRetry, child: const Text('Retry')),
                if (onBrowseShops != null) ...[
                  VGapPx(8),
                  TextButton(
                    onPressed: onBrowseShops,
                    child: const Text('Browse food shops'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
