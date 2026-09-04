import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../cart/application/cart_provider.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/profile_models.dart';
import '../../profile/presentation/widgets/wishlist_widgets.dart';
import '../../shops/presentation/shop_catalogue_navigation.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../catalog/data/catalog_ui_mapper.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../shops/data/shops_models.dart';
import '../data/product_detail_resolver.dart';
import '../data/product_models.dart';
import '../data/products_mock_data.dart';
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
    final resolved = localProductForRoute(
      productId: productId,
      extra: product,
    );

    if (resolved != null) {
      return _ProductDetailBody(product: resolved);
    }

    if (!AppConfig.useApi) {
      return _notFoundScaffold(r);
    }

    final detailAsync = ref.watch(productDetailProvider(productId));
    return detailAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.homeBg,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _notFoundScaffold(r),
      data: (response) {
        final vendorAsync = ref.watch(vendorDetailProvider(response.vendorId));
        return vendorAsync.when(
          loading: () => const Scaffold(
            backgroundColor: AppColors.homeBg,
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => _notFoundScaffold(r),
          data: (vendor) {
            final shop = VendorUiMapper.toShopItem(vendor);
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

class _ProductDetailBody extends ConsumerStatefulWidget {
  const _ProductDetailBody({
    required this.product,
    this.vendorId,
    this.shop,
  });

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
    final added = ref
        .read(profileProvider.notifier)
        .toggleWishlist(WishlistItem.fromProduct(item));
    if (added) {
      showWishlistSavedToast(context);
    }
  }

  Future<void> _share() async {
    final text = '${product.name} from ${product.seller.name} on Nazdikwala';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  void _openSearch() {
    if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.search);
    }
  }

  void _openShop() {
    if (GoRouter.maybeOf(context) != null) {
      openShopCatalogue(context, product.seller.shopId);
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
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(6),
              Text(
                product.netQuantityDisplay,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  color: AppColors.textSecondary,
                ),
              ),
              VGapPx(12),
              Text(
                'Sold by ${product.seller.name} · ${product.seller.distance}',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(8),
              Text(
                product.information ??
                    'Pickup and seller delivery where available.',
                style: GoogleFonts.inter(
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
                    LucideIcons.search,
                    color: AppColors.homeNavActive,
                  ),
                  title: const Text('Search'),
                  onTap: () {
                    Navigator.pop(context);
                    _openSearch();
                  },
                ),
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
                        style: GoogleFonts.inter(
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
    final heroHeight = ProductDetailGallery.coverHeightFor(r);
    final wishlisted = ref.watch(
      profileProvider.select(
        (profile) =>
            profile.wishlist.any((item) => item.productId == product.id),
      ),
    );
    final wishlistedIds = ref
        .watch(profileProvider)
        .wishlist
        .map((item) => item.productId)
        .toSet();
    final catalogueAsync = widget.vendorId == null || widget.shop == null
        ? null
        : ref.watch(vendorCatalogueProvider(widget.vendorId!));
    final relatedProducts = catalogueAsync?.maybeWhen(
          data: (catalogue) => catalogue.allProducts
              .where((item) => item.id != product.id)
              .map(
                (item) => CatalogUiMapper.toProductDetailFromCatalogProduct(
                  product: item,
                  shop: widget.shop!,
                ),
              )
              .toList(),
          orElse: () => <ProductDetail>[],
        ) ??
        <ProductDetail>[];
    final similar = relatedProducts.isNotEmpty
        ? relatedProducts.take(6).toList()
        : (AppConfig.useApi
            ? const <ProductDetail>[]
            : ProductsMockData.similarTo(product.id));
    final alsoLike = relatedProducts.length > 1
        ? relatedProducts.skip(1).take(6).toList()
        : (AppConfig.useApi
            ? const <ProductDetail>[]
            : ProductsMockData.youMightAlsoLike(product.id));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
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
                        height: heroHeight,
                        wishlisted: wishlisted,
                        onBack: () => Navigator.of(context).maybePop(),
                        onToggleWishlist: () => _toggleWishlist(product),
                        onShare: _share,
                        onMore: _showMoreSheet,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          ProductDetailInfoSheet(
                            product: product,
                            onOpenShop: _openShop,
                          ),
                          VGapPx(12),
                          ProductDetailPriceHistory(
                            entries: product.priceHistory,
                            isPremium: ref.watch(profileProvider).isPremium,
                            onUpgrade: () =>
                                context.push(AppRoutes.profilePremium),
                          ),
                          VGapPx(12),
                          ProductDetailServiceCards(
                            product: product,
                            fulfillment: _fulfillment,
                          ),
                          VGapPx(16),
                          ProductDetailFulfillmentSection(
                            options: product.fulfillmentOptions,
                            selected: _fulfillment,
                            onSelected: (value) {
                              setState(() => _fulfillment = value);
                            },
                          ),
                          VGapPx(8),
                          ProductDetailAccordions(product: product),
                          VGapPx(8),
                          ProductDetailProductRail(
                            title: 'Similar Products',
                            products: similar,
                            wishlistedIds: wishlistedIds,
                            onOpen: _openProduct,
                            onAdd: (item) => ref
                                .read(cartProvider.notifier)
                                .addProduct(item),
                            onToggleWishlist: _toggleWishlist,
                          ),
                          ProductDetailProductRail(
                            title: 'You might also like',
                            products: alsoLike,
                            wishlistedIds: wishlistedIds,
                            onOpen: _openProduct,
                            onAdd: (item) => ref
                                .read(cartProvider.notifier)
                                .addProduct(item),
                            onToggleWishlist: _toggleWishlist,
                          ),
                          VGapPx(36),
                        ],
                      ),
                    ),
                  ],
                ),
                ProductDetailCompactBar(
                  product: product,
                  wishlisted: wishlisted,
                  visible: _showCompactBar,
                  onBack: () => Navigator.of(context).maybePop(),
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
    );
  }
}
