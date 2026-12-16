import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/application/discovery_radius.dart';
import '../../../discovery/data/vendor_ui_mapper.dart';
import '../../../onboarding/application/onboarding_provider.dart';
import '../../../products/presentation/product_navigation.dart';
import '../../../profile/application/profile_provider.dart';
import '../../../search/data/search_models.dart';
import '../../../search/presentation/widgets/explore_feed_widgets.dart';
import '../../../shops/presentation/shop_navigation.dart';
import '../../../profile/presentation/premium_gate.dart';

/// New shops, products, food, services and shops near the user: the feed the
/// Explore "All" tab used to show, now part of Home.
class HomeNearbyFeed extends ConsumerWidget {
  const HomeNearbyFeed({super.key});

  DiscoveryQueryParams _params(
    WidgetRef ref, {
    String? kind,
    String? category,
  }) {
    return exploreDiscoveryParams.copyWith(
      radiusMeters: clientDiscoveryRadius(
        isPremium: ref.watch(isPremiumProvider),
        premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
      ),
      vendorKind: kind,
      category: category,
    );
  }

  void _open(BuildContext context, ExploreTile tile) {
    final productId = tile.productId;
    if (productId != null && productId.isNotEmpty) {
      openProductDetail(context, productId);
      return;
    }
    final shopId = tile.shopId;
    if (shopId != null && shopId.isNotEmpty) openShopDetail(context, shopId);
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    ExploreTile tile,
    bool isFavorite,
  ) async {
    final shopId = tile.shopId;
    if (shopId == null) return;
    if (!ref.read(onboardingProvider).isAuthenticated) {
      context.go(AppRoutes.welcome);
      return;
    }
    if (!isFavorite && !allowSave(context, ref, SaveKind.shop)) return;
    final notifier = ref.read(profileProvider.notifier);
    try {
      if (isFavorite) {
        await notifier.removeFavorite(shopId);
      } else {
        await notifier.addFavorite(shopId, name: tile.headerTitle);
      }
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update favourites. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(discoveryResultProvider(_params(ref)));
    final food = ref.watch(
      discoveryResultProvider(
        _params(ref, kind: 'SHOP', category: 'restaurant-food'),
      ),
    );
    final services = ref.watch(
      discoveryResultProvider(_params(ref, kind: 'SERVICE_PROVIDER')),
    );
    final favorites = ref.watch(profileProvider).favorites;

    List<ExploreTile> shopsOf(AsyncValue<dynamic> value) =>
        (value.asData?.value?.vendors as List?)
            ?.map((v) => VendorUiMapper.toExploreTileFromVendor(v))
            .toList() ??
        const [];

    final shops = shopsOf(all);
    final products = [
      for (final p in (all.asData?.value.products ?? const []))
        VendorUiMapper.toExploreTileFromProduct(p),
    ];
    final foodTiles = shopsOf(food);
    final serviceTiles = shopsOf(services);
    if (shops.isEmpty && products.isEmpty) return const SizedBox.shrink();

    Widget shopCard(BuildContext context, ExploreTile tile, double width) {
      final fav =
          tile.isFavorite || favorites.any((f) => f.vendorId == tile.shopId);
      return ExploreShopCard(
        width: width,
        tile: tile,
        onTap: () => _open(context, tile),
        isFavorite: fav,
        onFavoriteTap: tile.shopId == null
            ? null
            : () => _toggleFavorite(context, ref, tile, fav),
      );
    }

    Widget productCard(BuildContext context, ExploreTile tile, double width) =>
        exploreProductTile(
          context,
          tile,
          width,
          onTap: () => _open(context, tile),
        );

    List<Widget> rail(
      String title,
      List<ExploreTile> items,
      ExploreCardBuilder card,
    ) => items.isEmpty
        ? const []
        : [
            ExploreSectionHeader(title: title),
            const VGapPx(10),
            ExploreRail(tiles: items.take(10).toList(), card: card),
            const VGapPx(18),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const VGapPx(20),
        if (shops.length >= 3) ...[
          const ExploreSectionHeader(title: 'New nearby'),
          const VGapPx(12),
          ExploreNewNearbyRow(
            shops: shops.take(8).toList(),
            onTap: (tile) => _open(context, tile),
          ),
          const VGapPx(14),
        ],
        ...rail('Products near you', products, productCard),
        ...rail('Food near you', foodTiles, shopCard),
        ...rail('Services near you', serviceTiles, shopCard),
        if (shops.isNotEmpty) ...[
          const ExploreSectionHeader(title: 'Shops near you'),
          const VGapPx(10),
          ExploreCardGrid(tiles: shops.take(6).toList(), card: shopCard),
        ],
      ],
    );
  }
}
