import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/utils/share_link.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/data/cart_formatters.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../products/presentation/product_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/profile_models.dart';
import '../../profile/presentation/widgets/wishlist_widgets.dart';
import '../../cart/data/cart_models.dart';
import '../../catalog/application/catalog_provider.dart';
import '../data/shop_catalogue_models.dart';
import '../../profile/presentation/premium_gate.dart';
import 'shop_navigation.dart';
import 'widgets/shop_catalogue_widgets.dart';

class ShopCatalogueScreen extends ConsumerStatefulWidget {
  const ShopCatalogueScreen({super.key, required this.shopId});

  final String shopId;

  @override
  ConsumerState<ShopCatalogueScreen> createState() =>
      _ShopCatalogueScreenState();
}

class _ShopCatalogueScreenState extends ConsumerState<ShopCatalogueScreen> {
  late final TextEditingController _searchController;
  String _categoryId = ShopCatalogueCategory.allId;
  String _query = '';
  bool _searching = false;
  bool _vegOnly = false;
  bool _offersOnly = false;
  bool _hideBanner = false;
  CatalogueSortType _sort = CatalogueSortType.relevance;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _share(String shopName, String? code) => shareLink(
    context,
    message: 'Browse the $shopName catalogue on Gloxal',
    link: ShareLinks.shop(widget.shopId, code: code),
  );

  void _showAddresses() {
    final addresses = ref.read(profileProvider).addresses;
    final r = context.r;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(8), r.rh(12)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final address in addresses)
                  ListTile(
                    title: Text(address.label),
                    subtitle: Text(address.fullLine),
                    trailing: address.isDefault
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: r.sp(18),
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(profileProvider.notifier)
                          .setDefaultAddress(address.id);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogueAsync = ref.watch(
      vendorShopCatalogueProvider(widget.shopId),
    );
    final addresses = ref.watch(profileAddressesProvider);
    final wishlist = ref.watch(
      profileProvider.select((state) => state.wishlist),
    );
    final cart = ref.watch(cartProvider);
    final r = context.r;

    return catalogueAsync.when(
      skipLoadingOnReload: true,
      loading: () => const SkeletonDetailChrome(),
      error: (error, _) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  ref.invalidate(vendorShopCatalogueProvider(widget.shopId));
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (bundle) => _buildCatalogue(
        context,
        bundle.catalogue,
        addresses,
        wishlist,
        cart,
        r,
      ),
    );
  }

  Widget _buildCatalogue(
    BuildContext context,
    ShopCatalogue catalogue,
    List<SavedAddress> addresses,
    List<WishlistItem> wishlist,
    CartState cart,
    AppResponsive r,
  ) {
    final shop = catalogue.shop;

    final defaultAddress = addresses
        .where((address) => address.isDefault)
        .followedBy(addresses)
        .firstOrNull;
    final label = defaultAddress?.label ?? 'Home';
    final street = defaultAddress == null
        ? 'your area'
        : [
            if (defaultAddress.houseNumber.isNotEmpty)
              defaultAddress.houseNumber,
            defaultAddress.street,
          ].join(' ');
    final addressLine = 'Delivering to $label: $street';

    final visible = ShopCatalogueQuery.apply(
      products: catalogue.products,
      categoryId: _categoryId,
      query: _query,
      vegOnly: _vegOnly,
      offersOnly: _offersOnly,
      sort: _sort,
    );

    final remaining =
        catalogue.freeDeliveryMin - cart.subtotalForSeller(shop.id);
    final shopItemCount = cart.itemCountForSeller(shop.id);
    final shopSubtotal = cart.subtotalForSeller(shop.id);
    final hasShopItems = shopItemCount > 0;
    final showBanner =
        shop.supportsDelivery && !_hideBanner && catalogue.products.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ShopCatalogueHeader(
              title: shop.name,
              onViewStore: () => openShopDetail(context, shop.id),
              addressLine: addressLine,
              searching: _searching,
              searchController: _searchController,
              onBack: () => popOrGoHome(context),
              onToggleSearch: () {
                setState(() {
                  _searching = !_searching;
                  if (!_searching) {
                    _searchController.clear();
                    _query = '';
                  }
                });
              },
              onShare: () => _share(shop.name, shop.nazdikwalaId),
              onAddressTap: _showAddresses,
              onSearchChanged: (value) => setState(() => _query = value),
            ),
            ShopCatalogueFilterBar(
              showVegFilter: catalogue.showVegFilter,
              vegOnly: _vegOnly,
              offersOnly: _offersOnly,
              sort: _sort,
              onFilters: () => showCatalogueFiltersSheet(
                context: context,
                showVegFilter: catalogue.showVegFilter,
                vegOnly: _vegOnly,
                offersOnly: _offersOnly,
                onVegChanged: (value) => setState(() => _vegOnly = value),
                onOffersChanged: (value) => setState(() => _offersOnly = value),
              ),
              onSort: () => showCatalogueSortSheet(
                context: context,
                selected: _sort,
                onSelected: (value) => setState(() => _sort = value),
              ),
              onToggleVeg: () => setState(() => _vegOnly = !_vegOnly),
            ),
            VGapPx(8),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShopCatalogueSidebar(
                    categories: catalogue.categories,
                    selectedId: _categoryId,
                    onSelected: (id) => setState(() => _categoryId = id),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.border.withValues(alpha: 0.8),
                  ),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Text(
                              'No products match these filters',
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(13),
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final gap = r.rw(6);
                              final space = constraints.maxWidth - r.rw(14);
                              // Two beside the sidebar, as Blinkit does; more
                              // only where there is tablet width.
                              final columns = space < 520 ? 2 : 3;
                              final tile =
                                  (space - gap * (columns - 1)) / columns;
                              return GridView.builder(
                                padding: EdgeInsets.fromLTRB(
                                  r.rw(6),
                                  r.rh(6),
                                  r.rw(8),
                                  r.rh(showBanner ? 108 : 24),
                                ),
                                physics: const BouncingScrollPhysics(),
                                itemCount: visible.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      mainAxisSpacing: r.rh(8),
                                      crossAxisSpacing: gap,
                                      mainAxisExtent:
                                          ShopCatalogueProductCard.height(
                                            context,
                                            tile,
                                          ),
                                    ),
                                itemBuilder: (context, index) {
                                  final product = visible[index];
                                  final lineKey = '${shop.id}::${product.id}';
                                  final quantity = cart.quantityFor(
                                    sellerId: shop.id,
                                    productId: product.id,
                                  );
                                  return ShopCatalogueProductCard(
                                    width: tile,
                                    product: product,
                                    quantity: quantity,
                                    wishlisted: wishlist.any(
                                      (item) => item.productId == product.id,
                                    ),
                                    onOpen: () => openProductDetail(
                                      context,
                                      product.id,
                                      product: product.toProductDetail(shop),
                                    ),
                                    onAdd: () {
                                      addProductToCart(
                                        context,
                                        ref,
                                        product.toProductDetail(shop),
                                      );
                                    },
                                    onIncrement: () {
                                      ref
                                          .read(cartProvider.notifier)
                                          .incrementQuantity(lineKey);
                                    },
                                    onDecrement: () {
                                      ref
                                          .read(cartProvider.notifier)
                                          .decrementQuantity(lineKey);
                                    },
                                    onToggleWishlist: () {
                                      if (!ref
                                              .read(profileProvider.notifier)
                                              .isWishlisted(product.id) &&
                                          !allowSave(
                                            context,
                                            ref,
                                            SaveKind.product,
                                          )) {
                                        return;
                                      }
                                      final added = ref
                                          .read(profileProvider.notifier)
                                          .toggleWishlist(
                                            WishlistItem.fromProduct(
                                              product.toProductDetail(shop),
                                            ),
                                          );
                                      if (added) {
                                        showWishlistSavedToast(context);
                                      }
                                    },
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: (!showBanner && !hasShopItems)
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showBanner)
                  SafeArea(
                    bottom: !hasShopItems,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        r.rw(12),
                        r.rh(4),
                        r.rw(12),
                        r.rh(hasShopItems ? 4 : 8),
                      ),
                      child: ShopCatalogueDeliveryBanner(
                        remaining: remaining < 0 ? 0 : remaining,
                        onClose: () => setState(() => _hideBanner = true),
                      ),
                    ),
                  ),
                if (hasShopItems)
                  ShopCatalogueViewCartBar(
                    itemCount: shopItemCount,
                    priceLabel: CartFormatters.inr(shopSubtotal),
                    onTap: () => goToCart(context),
                  ),
              ],
            ),
    );
  }
}
