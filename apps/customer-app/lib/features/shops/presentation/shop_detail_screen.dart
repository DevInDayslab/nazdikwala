import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../food/data/food_mock_data.dart';
import '../../food/presentation/widgets/food_widgets.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../catalog/data/catalog_models.dart';
import '../../catalog/data/catalog_ui_mapper.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/discovery_models.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../data/shops_mock_data.dart';
import '../data/shops_models.dart';
import 'shop_catalogue_navigation.dart';
import 'widgets/shop_detail_content.dart';
import 'widgets/shop_detail_header.dart';

class ShopDetailScreen extends ConsumerStatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});

  final String shopId;

  @override
  ConsumerState<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends ConsumerState<ShopDetailScreen> {
  final _scrollController = ScrollController();

  bool _isFavorite = false;
  bool _showCompactBar = false;
  ShopFulfillmentMode _fulfillment = ShopFulfillmentMode.visit;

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

  void _openDirections(ShopItem shop) {
    _showMessage('Directions to ${shop.name} coming soon');
  }

  void _openBooking(ShopItem shop) {
    final restaurant = FoodMockData.tryRestaurantFor(shop.id);
    if (shop.isRestaurant && restaurant != null) {
      showRestaurantBookingSheet(context: context, restaurant: restaurant);
      return;
    }
    _showMessage(
      shop.isRestaurant ? 'Table booking coming soon' : 'Booking coming soon',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _shareShop(ShopItem shop) async {
    final id = shop.nazdikwalaId;
    final text = id == null ? shop.name : '${shop.name} on Nazdikwala ($id)';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showMessage('Shop details copied');
  }

  void _showShopInfo(ShopDetail detail) {
    final shop = detail.shop;
    final r = context.r;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(r.rw(20), r.rh(16), r.rw(20), r.rh(28)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                shop.name,
                style: GoogleFonts.inter(
                  fontSize: r.sp(18),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(12),
              _InfoLine(
                label: 'Category',
                value: shop.category ?? 'Local shop',
              ),
              _InfoLine(label: 'Hours', value: shop.hoursLabel),
              if (shop.locality != null)
                _InfoLine(label: 'Area', value: shop.locality!),
              if (shop.nazdikwalaId != null)
                _InfoLine(label: 'Nazdikwala ID', value: shop.nazdikwalaId!),
              _InfoLine(
                label: 'Status',
                value: shop.isVerified ? 'Verified shop' : 'Unverified',
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMoreSheet(ShopDetail detail) {
    final r = context.r;
    final shop = detail.shop;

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
                    LucideIcons.navigation,
                    color: AppColors.homeNavActive,
                  ),
                  title: const Text('Directions'),
                  onTap: () {
                    Navigator.pop(context);
                    _openDirections(shop);
                  },
                ),
                ListTile(
                  leading: Icon(
                    LucideIcons.share2,
                    color: AppColors.homeNavActive,
                  ),
                  title: const Text('Share shop'),
                  onTap: () {
                    Navigator.pop(context);
                    _shareShop(shop);
                  },
                ),
                ListTile(
                  leading: const Icon(LucideIcons.flag, color: AppColors.error),
                  title: const Text('Report issue'),
                  onTap: () {
                    Navigator.pop(context);
                    _showReportSheet(shop);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportSheet(ShopItem shop) {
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
            padding: EdgeInsets.fromLTRB(
              r.rw(20),
              r.rh(16),
              r.rw(20),
              r.rh(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report ${shop.name}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(18),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(6),
                Text(
                  'Tell us if this listing looks fraudulent or fake. Reports are reviewed by the team.',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                VGapPx(12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fraud'),
                  subtitle: const Text('Suspicious activity or payment issues'),
                  onTap: () => _submitReport(ShopReportReason.fraud),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fake listing'),
                  subtitle: const Text(
                    'This shop does not exist or is misrepresented',
                  ),
                  onTap: () => _submitReport(ShopReportReason.fakeListing),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _submitReport(ShopReportReason reason) {
    Navigator.pop(context);
    _showMessage(
      reason == ShopReportReason.fraud
          ? 'Fraud report submitted'
          : 'Fake listing report submitted',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.useApi) {
      final shop = ShopsMockData.shopById(widget.shopId);
      if (shop == null) {
        return Scaffold(
          backgroundColor: AppColors.homeBg,
          body: Center(
            child: Text(
              'Shop not found',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          ),
        );
      }
      final detail = ShopsMockData.detailFor(widget.shopId);
      return _buildDetailView(
        detail: detail,
        cataloguePreviews: detail.products,
        isServiceProvider: false,
        similar: ShopsMockData.similarTo(widget.shopId),
      );
    }

    final vendorAsync = ref.watch(vendorDetailProvider(widget.shopId));
    final isServiceProvider = vendorAsync.maybeWhen(
      data: (vendor) => vendor.vendorKind == 'SERVICE_PROVIDER',
      orElse: () => false,
    );
    final productsAsync = isServiceProvider
        ? const AsyncValue<List<DiscoveryProduct>>.data([])
        : ref.watch(vendorProductsProvider(widget.shopId));
    final servicesAsync = isServiceProvider
        ? ref.watch(vendorServicesCatalogueProvider(widget.shopId))
        : const AsyncValue.data(VendorServiceCatalogue());

    return vendorAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  ref.invalidate(vendorDetailProvider(widget.shopId));
                  ref.invalidate(vendorProductsProvider(widget.shopId));
                  ref.invalidate(vendorServicesCatalogueProvider(widget.shopId));
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (vendor) {
        final isServiceProvider = vendor.vendorKind == 'SERVICE_PROVIDER';
        final products = productsAsync.maybeWhen(
          data: (value) => value,
          orElse: () => <DiscoveryProduct>[],
        );
        final serviceItems = servicesAsync.maybeWhen(
          data: (catalogue) => catalogue.allServices,
          orElse: () => const <CatalogServiceItem>[],
        );
        final detail = VendorUiMapper.toShopDetail(vendor, products);
        final cataloguePreviews = isServiceProvider
            ? serviceItems
                .map(CatalogUiMapper.toShopServicePreview)
                .toList()
            : detail.products;
        final similar = <ShopItem>[];

        return _buildDetailView(
          detail: detail,
          cataloguePreviews: cataloguePreviews,
          isServiceProvider: isServiceProvider,
          similar: similar,
        );
      },
    );
  }

  Widget _buildDetailView({
    required ShopDetail detail,
    required List<ShopProductPreview> cataloguePreviews,
    required bool isServiceProvider,
    required List<ShopItem> similar,
  }) {
    final shop = detail.shop;
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShopDetailHero(
                  shop: shop,
                  isFavorite: _isFavorite,
                  onBack: () => context.pop(),
                  onFavoriteToggle: () {
                    setState(() => _isFavorite = !_isFavorite);
                  },
                  onShare: () => _shareShop(shop),
                  onMore: () => _showMoreSheet(detail),
                ),
                Transform.translate(
                  offset: Offset(0, -r.rh(28)),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), 0),
                    child: ShopDetailInfoCard(
                      shop: shop,
                      onInfo: () => _showShopInfo(detail),
                      onCall: () => _showMessage('Calling coming soon'),
                      onChat: () => openShopChat(context, shop.id),
                      onDirections: () => _openDirections(shop),
                      onBook: shop.supportsBooking
                          ? () => _openBooking(shop)
                          : null,
                    ),
                  ),
                ),
                Padding(
                  padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (shop.supportsDelivery) ...[
                        ShopDetailFulfillmentToggle(
                          shop: shop,
                          selected: _fulfillment,
                          onSelected: (mode) {
                            setState(() => _fulfillment = mode);
                          },
                        ),
                        VGapPx(16),
                      ],
                      ShopDetailOffersSection(offers: detail.offers),
                      VGapPx(16),
                    ],
                  ),
                ),
                ShopDetailProductsSection(
                  products: cataloguePreviews,
                  title: isServiceProvider
                      ? 'Services'
                      : shop.isRestaurant
                          ? 'Menu'
                          : 'Products',
                  subtitle: isServiceProvider
                      ? 'Available services'
                      : shop.isRestaurant
                          ? 'Popular dishes'
                          : 'From this shop',
                  icon: isServiceProvider
                      ? LucideIcons.sparkles
                      : shop.isRestaurant
                          ? LucideIcons.utensils
                          : LucideIcons.tag,
                  carousel: shop.isRestaurant && !isServiceProvider,
                  onViewAll: !isServiceProvider && cataloguePreviews.isNotEmpty
                      ? () => openShopCatalogue(context, shop.id)
                      : null,
                ),
                Padding(
                  padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(8),
                      ShopDetailLinkRow(
                        title: 'Hours & shop ID',
                        subtitle: shop.nazdikwalaId,
                        onTap: () => _showShopInfo(detail),
                      ),
                      ShopDetailLinkRow(
                        title: 'Report issue',
                        subtitle:
                            'If you notice fraud or a fake listing, please tell us.',
                        onTap: () => _showReportSheet(shop),
                      ),
                      VGapPx(8),
                      if (detail.about != null) ...[
                        ShopDetailAboutSection(
                          shopName: shop.name,
                          about: detail.about!,
                        ),
                        VGapPx(22),
                      ],
                      ShopDetailGallerySection(highlights: detail.highlights),
                      VGapPx(22),
                      ShopDetailRatingsSection(
                        shop: shop,
                        reviews: detail.reviews,
                        reviewHighlight: detail.reviewHighlight,
                      ),
                      VGapPx(22),
                      ShopDetailSimilarSection(shops: similar),
                      VGapPx(32),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ShopDetailCompactBar(
            shop: shop,
            isFavorite: _isFavorite,
            visible: _showCompactBar,
            onBack: () => context.pop(),
            onFavoriteToggle: () {
              setState(() => _isFavorite = !_isFavorite);
            },
            onShare: () => _shareShop(shop),
            onMore: () => _showMoreSheet(detail),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.only(bottom: r.rh(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: r.rw(120),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
