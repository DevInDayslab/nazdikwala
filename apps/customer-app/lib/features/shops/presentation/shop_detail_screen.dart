import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/utils/maps_launcher.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../food/data/food_mock_data.dart';
import '../../food/presentation/widgets/food_widgets.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/report_repository.dart';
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
  bool _favoriteInFlight = false;
  bool _favoriteInitializedFromVendor = false;
  bool _showCompactBar = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _isFavorite = ref
        .read(profileProvider)
        .favorites
        .any((item) => item.vendorId == widget.shopId);
  }

  void _syncFavoriteFromVendor(bool isFavorite) {
    if (_favoriteInitializedFromVendor) return;
    _favoriteInitializedFromVendor = true;
    if (_isFavorite == isFavorite) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _isFavorite = isFavorite);
    });
  }

  Future<void> _toggleFavorite(ShopItem shop) async {
    if (_favoriteInFlight) return;

    if (!ref.read(onboardingProvider).isAuthenticated) {
      context.go(AppRoutes.welcome);
      return;
    }

    final previous = _isFavorite;
    final next = !previous;
    setState(() => _isFavorite = next);
    _favoriteInFlight = true;

    try {
      final notifier = ref.read(profileProvider.notifier);
      if (next) {
        await notifier.addFavorite(shop.id, name: shop.name);
      } else {
        await notifier.removeFavorite(shop.id);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _isFavorite = previous);
      _showMessage(
        error is ApiException
            ? error.message
            : 'Could not update favourite. Try again.',
      );
    } finally {
      _favoriteInFlight = false;
    }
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

  Future<void> _openDirections(ShopItem shop) async {
    final query = [
      shop.name,
      if (shop.address != null && shop.address!.trim().isNotEmpty) shop.address,
      if (shop.locality != null && shop.locality!.trim().isNotEmpty)
        shop.locality,
    ].join(', ');
    await launchMapsDirections(
      latitude: shop.latitude,
      longitude: shop.longitude,
      query: query,
      onError: _showMessage,
    );
  }

  void _openBooking(ShopItem shop) {
    if (AppConfig.useApi) {
      showShopTableBookingSheet(
        context: context,
        vendorId: shop.id,
        shopName: shop.name,
      );
      return;
    }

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
    await SharePlus.instance.share(ShareParams(text: text));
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
    final detailsController = TextEditingController();
    ShopReportReason? selectedReason;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(20),
                  r.rh(16),
                  r.rw(20),
                  r.rh(20) + MediaQuery.viewInsetsOf(sheetContext).bottom,
                ),
                child: SingleChildScrollView(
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
                      for (final option in _reportReasonOptions)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(option.label),
                          selected: selectedReason == option.reason,
                          onTap: () {
                            setSheetState(() => selectedReason = option.reason);
                          },
                        ),
                      VGapPx(8),
                      TextField(
                        controller: detailsController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Additional details',
                          hintText: 'Optional',
                        ),
                      ),
                      VGapPx(12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: selectedReason == null
                              ? null
                              : () => _submitReport(
                                    selectedReason!,
                                    details: detailsController.text,
                                  ),
                          child: const Text('Submit'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(detailsController.dispose);
  }

  Future<void> _submitReport(
    ShopReportReason reason, {
    String? details,
  }) async {
    Navigator.pop(context);
    final trimmed = details?.trim();
    if (!AppConfig.useApi) {
      _showMessage('Report submitted');
      return;
    }

    try {
      await ref.read(reportRepositoryProvider).createReport(
            reason: _toReportReasonApi(reason),
            vendorId: widget.shopId,
            details: trimmed,
          );
      if (!mounted) return;
      _showMessage('Report submitted. Our team will review it.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on Object catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    }
  }

  Widget _buildMockDetailView() {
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

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.useApi) {
      return _buildMockDetailView();
    }

    // Start products with vendor so the preview strip is not a second RTT.
    ref.watch(vendorProductsProvider(widget.shopId));
    final vendorAsync = ref.watch(vendorDetailProvider(widget.shopId));

    return vendorAsync.when(
      skipLoadingOnReload: true,
      loading: () => _ShopDetailLoadingScaffold(onBack: () => popOrGoHome(context)),
      error: (error, _) {
        return _ShopDetailErrorScaffold(
          message: error.toString(),
          onBack: () => popOrGoHome(context),
          onRetry: () {
            ref.invalidate(vendorDetailProvider(widget.shopId));
            ref.invalidate(vendorProductsProvider(widget.shopId));
            ref.invalidate(vendorServicesCatalogueProvider(widget.shopId));
          },
        );
      },
      data: (vendor) {
        _syncFavoriteFromVendor(vendor.isFavorite);
        return _ShopDetailLoadedView(
          shopId: widget.shopId,
          vendor: vendor,
          buildDetailView: _buildDetailView,
        );
      },
    );
  }

  Widget _buildDetailView({
    required ShopDetail detail,
    required List<ShopProductPreview> cataloguePreviews,
    required bool isServiceProvider,
    required List<ShopItem> similar,
    bool catalogueLoading = false,
  }) {
    final shop = detail.shop;
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShopDetailHero(
                    shop: shop,
                    isFavorite: _isFavorite,
                    onBack: () => popOrGoHome(context),
                    onFavoriteToggle: () => _toggleFavorite(shop),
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
                        onCall: () => launchPhoneCall(
                          shop.phone,
                          onError: _showMessage,
                        ),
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
                        ShopDetailOffersSection(offers: detail.offers),
                        VGapPx(16),
                      ],
                    ),
                  ),
                  ShopDetailProductsSection(
                    products: cataloguePreviews,
                    isLoading: catalogueLoading,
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
                    onViewAll:
                        !isServiceProvider && cataloguePreviews.isNotEmpty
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
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ShopDetailCompactBar(
              shop: shop,
              isFavorite: _isFavorite,
              visible: _showCompactBar,
              onBack: () => popOrGoHome(context),
              onFavoriteToggle: () => _toggleFavorite(shop),
              onShare: () => _shareShop(shop),
              onMore: () => _showMoreSheet(detail),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopDetailLoadedView extends ConsumerWidget {
  const _ShopDetailLoadedView({
    required this.shopId,
    required this.vendor,
    required this.buildDetailView,
  });

  final String shopId;
  final DiscoveryVendor vendor;
  final Widget Function({
    required ShopDetail detail,
    required List<ShopProductPreview> cataloguePreviews,
    required bool isServiceProvider,
    required List<ShopItem> similar,
    bool catalogueLoading,
  })
  buildDetailView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isServiceProvider = vendor.vendorKind == 'SERVICE_PROVIDER';
    final productsAsync = isServiceProvider
        ? const AsyncValue<List<DiscoveryProduct>>.data([])
        : ref.watch(vendorProductsProvider(shopId));
    final servicesAsync = isServiceProvider
        ? ref.watch(vendorServicesCatalogueProvider(shopId))
        : const AsyncValue.data(VendorServiceCatalogue());

    final products = productsAsync.maybeWhen(
      data: (value) => value,
      orElse: () => <DiscoveryProduct>[],
    );
    final serviceItems = servicesAsync.maybeWhen(
      data: (catalogue) => catalogue.allServices,
      orElse: () => const <CatalogServiceItem>[],
    );
    final productsLoading =
        !isServiceProvider && productsAsync.isLoading;
    final servicesLoading = isServiceProvider && servicesAsync.isLoading;
    final detail = VendorUiMapper.toShopDetail(vendor, products);
    final cataloguePreviews = isServiceProvider
        ? serviceItems.map(CatalogUiMapper.toShopServicePreview).toList()
        : detail.products;

    return buildDetailView(
      detail: detail,
      cataloguePreviews: cataloguePreviews,
      isServiceProvider: isServiceProvider,
      similar: const <ShopItem>[],
      catalogueLoading: productsLoading || servicesLoading,
    );
  }
}

class _ShopDetailLoadingScaffold extends StatelessWidget {
  const _ShopDetailLoadingScaffold({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Column(
        children: [
          SizedBox(
            height: r.rh(268),
            width: double.infinity,
            child: Stack(
              children: [
                const ColoredBox(
                  color: AppColors.background,
                  child: SizedBox.expand(),
                ),
                SafeArea(
                  child: Padding(
                    padding: r.headerPadding(),
                    child: AppBackButton(onPressed: onBack),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: Offset(0, -r.rh(28)),
            child: Padding(
              padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), 0),
              child: Container(
                height: r.rh(160),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(r.radiusXl),
                  border: Border.all(color: AppColors.border),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopDetailErrorScaffold extends StatelessWidget {
  const _ShopDetailErrorScaffold({
    required this.message,
    required this.onBack,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(r.rw(24)),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(onPressed: onBack),
              ),
              const Spacer(),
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
              const Spacer(),
            ],
          ),
        ),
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

const _reportReasonOptions = [
  (reason: ShopReportReason.fraud, label: 'Fraud'),
  (reason: ShopReportReason.fakeListing, label: 'Fake Listing'),
  (reason: ShopReportReason.poorService, label: 'Poor Service'),
  (reason: ShopReportReason.wrongItems, label: 'Wrong Items Delivered'),
  (reason: ShopReportReason.harassment, label: 'Harassment'),
  (reason: ShopReportReason.other, label: 'Other'),
];

ShopReportReasonApi _toReportReasonApi(ShopReportReason reason) {
  switch (reason) {
    case ShopReportReason.fraud:
      return ShopReportReasonApi.fraud;
    case ShopReportReason.fakeListing:
      return ShopReportReasonApi.fakeListing;
    case ShopReportReason.poorService:
      return ShopReportReasonApi.poorService;
    case ShopReportReason.wrongItems:
      return ShopReportReasonApi.wrongItems;
    case ShopReportReason.harassment:
      return ShopReportReasonApi.harassment;
    case ShopReportReason.other:
      return ShopReportReasonApi.other;
  }
}
