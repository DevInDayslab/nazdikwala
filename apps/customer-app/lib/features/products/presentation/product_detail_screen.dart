import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/utils/share_link.dart';
import '../../../core/config/app_config.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/utils/maps_launcher.dart';
import '../../../core/widgets/skeleton.dart';
import '../../catalog/data/catalog_models.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/data/cart_formatters.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../cart/presentation/floating_cart_pill.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/profile_models.dart';
import '../../profile/presentation/widgets/wishlist_widgets.dart';
import '../../shops/presentation/shop_catalogue_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../catalog/data/catalog_ui_mapper.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../shops/data/shops_models.dart';
import '../data/product_detail_resolver.dart';
import '../data/product_models.dart';
import '../data/products_mock_data.dart';
import '../../profile/presentation/premium_gate.dart';
import 'product_navigation.dart';
import 'widgets/product_detail_accordions.dart';
import 'widgets/product_detail_chrome.dart';
import 'widgets/product_detail_gallery.dart';
import 'widgets/product_detail_info_sheet.dart';
import 'widgets/product_detail_price_history.dart';
import 'widgets/product_detail_product_rail.dart';
import 'widgets/product_detail_service_cards.dart';
import 'widgets/product_detail_widgets.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productId, this.product});

  final String productId;
  final ProductDetail? product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final resolved = localProductForRoute(productId: productId, extra: product);

    if (resolved != null) {
      return _ProductDetailBody(product: resolved);
    }

    if (!AppConfig.useApi) {
      return _notFoundScaffold(r);
    }

    final detailAsync = ref.watch(productDetailProvider(productId));
    return detailAsync.when(
      skipLoadingOnReload: true,
      loading: () => const SkeletonDetailChrome(),
      error: (_, _) => _notFoundScaffold(r),
      data: (response) {
        final vendorAsync = ref.watch(vendorDetailProvider(response.vendorId));
        final vendor = vendorAsync.asData?.value;
        final shop = vendor != null
            ? VendorUiMapper.toShopItem(vendor)
            : _stubShopForProduct(response);
        final mapped = CatalogUiMapper.toProductDetail(
          product: response,
          shop: shop,
        );
        return _ProductDetailBody(
          product: mapped,
          vendorId: response.vendorId,
          shop: shop,
        );
      },
    );
  }

  Widget _notFoundScaffold(AppResponsive r) {
    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Center(
          child: Text(
            'Product not found',
            style: TextStyle(
              fontSize: r.sp(14),
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

ShopItem _stubShopForProduct(ProductDetailResponse product) {
  final seller = product.seller;
  final name = (seller?['name'] as String?)?.trim();
  return ShopItem(
    id: product.vendorId,
    name: name != null && name.isNotEmpty ? name : 'Shop',
    imageColor: AppColors.border,
    placeholderIcon: LucideIcons.store,
    imageUrl: seller?['imageUrl'] as String?,
    supportsDelivery: product.supportsDelivery,
  );
}

class _ProductDetailBody extends ConsumerStatefulWidget {
  const _ProductDetailBody({required this.product, this.vendorId, this.shop});

  final ProductDetail product;
  final String? vendorId;
  final ShopItem? shop;

  @override
  ConsumerState<_ProductDetailBody> createState() => _ProductDetailBodyState();
}

class _ProductDetailBodyState extends ConsumerState<_ProductDetailBody> {
  final _scrollController = ScrollController();
  ProductFulfillmentType _fulfillment = ProductFulfillmentType.pickup;
  bool _showCompactBar = false;

  ProductDetail get product => widget.product;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final shouldShow = _scrollController.offset > 180;
    if (shouldShow != _showCompactBar) {
      setState(() => _showCompactBar = shouldShow);
    }
  }

  void _toggleWishlist(ProductDetail item) {
    if (!ref.read(profileProvider.notifier).isWishlisted(item.id) &&
        !allowSave(context, ref, SaveKind.product)) {
      return;
    }
    final added = ref
        .read(profileProvider.notifier)
        .toggleWishlist(WishlistItem.fromProduct(item));
    if (added) {
      showWishlistSavedToast(context);
    }
  }

  Future<void> _share() async {
    String? code;
    if (AppConfig.useApi) {
      try {
        final detail = await ref
            .read(productDetailProvider(product.id).future)
            .timeout(const Duration(seconds: 6));
        code = detail.shortCode;
      } on Object catch (_) {
        // The long link still works.
      }
      if (!mounted) return;
    }
    await shareLink(
      context,
      message: '${product.name} from ${product.seller.name} on Gloxal',
      link: ShareLinks.product(product.id, code: code),
      imageUrl: product.imageUrl,
    );
  }

  Future<void> _openShopDirections() async {
    final seller = product.seller;
    final shop = widget.shop;
    await launchMapsDirections(
      latitude: shop?.latitude ?? seller.latitude,
      longitude: shop?.longitude ?? seller.longitude,
      query: mapsLocationQuery(
        name: seller.name,
        address: shop?.address ?? seller.address,
        locality: shop?.locality ?? seller.locality,
      ),
      onError: _showMessage,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  void _openShop() {
    if (GoRouter.maybeOf(context) != null) {
      openShopCatalogue(context, product.seller.shopId);
    }
  }

  void _viewStore() {
    if (GoRouter.maybeOf(context) != null) {
      openShopDetail(context, product.seller.shopId);
    }
  }

  void _openProduct(ProductDetail item) {
    if (GoRouter.maybeOf(context) != null) {
      openProductDetail(context, item.id, product: item);
    }
  }

  void _showInfoSheet() {
    final r = context.r;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            r.screenPadding.left,
            r.rh(16),
            r.screenPadding.right,
            r.rh(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: r.rw(36),
                  height: r.rh(4),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(r.radiusXl),
                  ),
                ),
              ),
              VGapPx(16),
              Text(
                product.name,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(6),
              Text(
                product.netQuantityDisplay,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  color: AppColors.textSecondary,
                ),
              ),
              VGapPx(12),
              Text(
                'Sold by ${product.seller.name} · ${product.seller.distance}',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(8),
              Text(
                product.information ??
                    'Pickup and seller delivery where available.',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMoreSheet() {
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
                ListTile(
                  leading: Icon(
                    LucideIcons.info,
                    color: AppColors.homeNavActive,
                  ),
                  title: const Text('Product details'),
                  onTap: () {
                    Navigator.pop(context);
                    _showInfoSheet();
                  },
                ),
                ListTile(
                  leading: Icon(
                    LucideIcons.images,
                    color: AppColors.homeNavActive,
                  ),
                  title: const Text('View images'),
                  onTap: () {
                    Navigator.pop(context);
                    _showGallerySheet();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showGallerySheet() {
    final r = context.r;
    final images = product.galleryImages;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (context) {
        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(14),
                  r.rw(8),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Product images',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(LucideIcons.x, size: r.iconMd),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  itemCount: images.isEmpty ? 1 : images.length,
                  itemBuilder: (context, index) {
                    final url = images.isEmpty
                        ? product.imageUrl
                        : images[index];
                    return Padding(
                      padding: EdgeInsets.all(r.rw(16)),
                      child: HomeCardImage(
                        width: double.infinity,
                        height: double.infinity,
                        imageColor: product.imageColor,
                        placeholderIcon: product.placeholderIcon,
                        imageUrl: url,
                        borderRadius: BorderRadius.circular(r.radiusLg),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final cart = ref.watch(cartProvider);
    final heroHeight = ProductDetailGallery.coverHeightFor(r);
    final wishlisted = ref.watch(
      profileProvider.select(
        (profile) =>
            profile.wishlist.any((item) => item.productId == product.id),
      ),
    );
    final wishlistedIds = ref
        .watch(profileProvider.select((state) => state.wishlist))
        .map((item) => item.productId)
        .toSet();
    // A product handed over by the cart or a shop list arrives without its
    // shop, so take it from the seller.
    final vendorId =
        widget.vendorId ??
        (AppConfig.useApi && product.seller.shopId.isNotEmpty
            ? product.seller.shopId
            : null);
    final shop =
        widget.shop ??
        ShopItem(
          id: vendorId ?? product.seller.shopId,
          name: product.seller.name,
          imageColor: product.seller.imageColor,
          placeholderIcon: product.seller.placeholderIcon,
          imageUrl: product.seller.imageUrl,
        );
    final catalogueAsync = vendorId == null
        ? null
        : ref.watch(vendorCatalogueProvider(vendorId));
    // From the seller's own catalogue: "similar" shares this product's
    // section or a word of its name; the shop strip has all the others.
    final catalogue = catalogueAsync?.asData?.value;
    final listed = catalogue?.allProducts
        .where((item) => item.id == product.id)
        .firstOrNull;
    final sectionId = listed?.catalogSectionId;
    final photos = listed?.galleryImageUrls ?? const <String>[];
    Set<String> words(String name) => name
        .toLowerCase()
        .split(RegExp(r'[^a-z]+'))
        .where((word) => word.length > 2)
        .toSet();
    final nameWords = words(product.name);
    final similar = <ProductDetail>[];
    final fromShop = <ProductDetail>[];
    for (final item in catalogue?.allProducts ?? const <CatalogProduct>[]) {
      if (item.id == product.id) continue;
      final detail = CatalogUiMapper.toProductDetailFromCatalogProduct(
        product: item,
        shop: shop,
      );
      fromShop.add(detail);
      final sameSection =
          sectionId != null && item.catalogSectionId == sectionId;
      if (sameSection || words(item.name).any(nameWords.contains)) {
        similar.add(detail);
      }
    }
    final hasCatalogue = similar.isNotEmpty || fromShop.isNotEmpty;
    if (!hasCatalogue && !AppConfig.useApi) {
      similar.addAll(ProductsMockData.similarTo(product.id));
      fromShop.addAll(ProductsMockData.youMightAlsoLike(product.id));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark status bar icons on these pale headers.
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.tile,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  CustomScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: ProductDetailGallery(
                          product: product,
                          photos: photos.length > product.galleryImages.length
                              ? photos
                              : product.galleryImages,
                          height: heroHeight,
                          wishlisted: wishlisted,
                          onBack: () => popOrGoHome(context),
                          onToggleWishlist: () => _toggleWishlist(product),
                          onShare: _share,
                          onMore: _showMoreSheet,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            ProductDetailInfoSheet(product: product),
                            ProductDetailShopLink(
                              product: product,
                              onOpenShop: _openShop,
                              onViewStore: _viewStore,
                            ),
                            ProductDetailProductRail(
                              title: 'Similar Products',
                              products: similar.take(10).toList(),
                              wishlistedIds: wishlistedIds,
                              onOpen: _openProduct,
                              onAdd: (item) =>
                                  addProductToCart(context, ref, item),
                              onToggleWishlist: _toggleWishlist,
                            ),
                            ProductDetailProductRail(
                              title: hasCatalogue
                                  ? 'More from ${product.seller.name}'
                                  : 'You might also like',
                              products: fromShop.take(10).toList(),
                              wishlistedIds: wishlistedIds,
                              onOpen: _openProduct,
                              onAdd: (item) =>
                                  addProductToCart(context, ref, item),
                              onToggleWishlist: _toggleWishlist,
                            ),
                            VGapPx(12),
                            ProductDetailFulfillmentSection(
                              options: product.fulfillmentOptions,
                              selected: _fulfillment,
                              onSelected: (value) {
                                setState(() => _fulfillment = value);
                              },
                            ),
                            VGapPx(16),
                            ProductDetailServiceCards(
                              product: product,
                              fulfillment: _fulfillment,
                              onOpenDirections: _openShopDirections,
                            ),
                            VGapPx(12),
                            ProductDetailAccordions(product: product),
                            VGapPx(12),
                            ProductDetailPriceHistory(
                              entries: product.priceHistory,
                              nearbySellers: product.nearbySellers,
                              isPremium: ref.watch(isPremiumProvider),
                              onUpgrade: () =>
                                  context.push(AppRoutes.profilePremium),
                              onOpenSeller: (seller) =>
                                  openProductDetail(context, seller.productId),
                            ),
                            VGapPx(12),
                            VGapPx(88),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: r.rh(8),
                    child: Center(
                      child: FloatingCartPill(
                        itemCount: cart.totalItemCount,
                        priceLabel: CartFormatters.inr(cart.subtotal),
                        imageUrls: [
                          for (final item in cart.items) item.imageUrl,
                        ],
                        onTap: () => goToCart(context),
                      ),
                    ),
                  ),
                  ProductDetailCompactBar(
                    product: product,
                    wishlisted: wishlisted,
                    visible: _showCompactBar,
                    onBack: () => popOrGoHome(context),
                    onToggleWishlist: () => _toggleWishlist(product),
                    onShare: _share,
                    onMore: _showMoreSheet,
                  ),
                ],
              ),
            ),
            ProductDetailBottomBar(product: product),
          ],
        ),
      ),
    );
  }
}
