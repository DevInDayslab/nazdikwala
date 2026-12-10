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
import '../../messages/data/messages_models.dart';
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
import '../../cart/application/cart_provider.dart';
import '../../cart/data/cart_formatters.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../data/shops_mock_data.dart';
import '../data/shops_models.dart';
import 'shop_catalogue_navigation.dart';
import 'widgets/shop_catalogue_widgets.dart';
import 'widgets/shop_busy_notice.dart';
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
    await launchMapsDirections(
      latitude: shop.latitude,
      longitude: shop.longitude,
      query: mapsLocationQuery(
        name: shop.name,
        address: shop.address,
        locality: shop.locality,
      ),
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
    final text = id == null ? shop.name : '${shop.name} on Gloxal ($id)';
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
                _InfoLine(label: 'Gloxal ID', value: shop.nazdikwalaId!),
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
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      _showReportSheet(shop);
                    });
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
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (sheetContext) {
        return _ShopReportSheet(
          shop: shop,
          onSubmit: (reason, {details}) {
            Navigator.pop(sheetContext);
            _sendShopReport(reason, details: details);
          },
        );
      },
    );
  }

  Future<void> _sendShopReport(
    ShopReportReason reason, {
    String? details,
  }) async {
    final trimmed = details?.trim();
    if (!AppConfig.useApi) {
      _showMessage('Report submitted');
      return;
    }

    try {
      await ref
          .read(reportRepositoryProvider)
          .createReport(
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
      loading: () =>
          _ShopDetailLoadingScaffold(onBack: () => popOrGoHome(context)),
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
    final cart = ref.watch(cartProvider);
    final shopItemCount = cart.itemCountForSeller(shop.id);
    final shopSubtotal = cart.subtotalForSeller(shop.id);
    final hasShopItems = shopItemCount > 0;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      bottomNavigationBar: hasShopItems
          ? ShopCatalogueViewCartBar(
              itemCount: shopItemCount,
              priceLabel: CartFormatters.inr(shopSubtotal),
              onTap: () => goToCart(context),
            )
          : null,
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
                        onCall: () =>
                            launchPhoneCall(shop.phone, onError: _showMessage),
                        onChat: () => openShopChat(
                          context,
                          shop.id,
                          launchHint: ShopChatLaunchHint(
                            shopId: shop.id,
                            title: shop.name,
                            imageUrl: shop.imageUrl,
                            phone: shop.phone,
                            shopIsOpen: shop.isOpen ?? true,
                          ),
                        ),
                        onDirections: () => _openDirections(shop),
                        onBook: shop.supportsBooking
                            ? () => _openBooking(shop)
                            : null,
                      ),
                    ),
                  ),
                  if (shop.isBusy) ...[
                    Padding(
                      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                      child: const ShopHighDemandNotice(),
                    ),
                    VGapPx(6),
                  ],
                  if (detail.offers.isNotEmpty)
                    Padding(
                      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShopDetailOffersSection(offers: detail.offers),
                          VGapPx(10),
                        ],
                      ),
                    ),
                  ShopDetailProductsSection(
                    shop: shop,
                    products: cataloguePreviews,
                    isLoading: catalogueLoading,
                    enableQuickAdd: !isServiceProvider,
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
                        VGapPx(2),
                        ShopDetailLinkRow(
                          title: 'Hours & shop ID',
                          icon: LucideIcons.clock,
                          subtitle: shop.nazdikwalaId,
                          onTap: () => _showShopInfo(detail),
                        ),
                        ShopDetailLinkRow(
                          title: 'Report issue',
                          icon: LucideIcons.flag,
                          subtitle:
                              'If you notice fraud or a fake listing, please tell us.',
                          onTap: () => _showReportSheet(shop),
                        ),
                        VGapPx(4),
                        if (detail.about != null) ...[
                          ShopDetailAboutSection(
                            shopName: shop.name,
                            about: detail.about!,
                          ),
                          VGapPx(14),
                        ],
                        ShopDetailGallerySection(highlights: detail.highlights),
                        VGapPx(14),
                        ShopDetailRatingsSection(
                          shop: shop,
                          reviews: detail.reviews,
                          reviewHighlight: detail.reviewHighlight,
                        ),
                        VGapPx(14),
                        ShopDetailSimilarSection(shops: similar),
                        VGapPx(20),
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
    final productsLoading = !isServiceProvider && productsAsync.isLoading;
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

class _ShopReportSheet extends StatefulWidget {
  const _ShopReportSheet({required this.shop, required this.onSubmit});

  final ShopItem shop;
  final void Function(ShopReportReason reason, {String? details}) onSubmit;

  @override
  State<_ShopReportSheet> createState() => _ShopReportSheetState();
}

class _ShopReportSheetState extends State<_ShopReportSheet> {
  final _detailsController = TextEditingController();
  ShopReportReason? _selectedReason;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final detailsLength = _detailsController.text.length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.rw(20),
        r.rh(12),
        r.rw(20),
        r.rh(20) + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: r.rw(36),
                height: r.rh(4),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(r.rw(999)),
                ),
              ),
            ),
            VGapPx(16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: r.rw(44),
                  height: r.rw(44),
                  decoration: const BoxDecoration(
                    color: AppColors.errorBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.shieldAlert,
                    size: r.sp(22),
                    color: AppColors.error,
                  ),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Report ${widget.shop.name}',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.25,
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
                    ],
                  ),
                ),
              ],
            ),
            VGapPx(16),
            for (final option in _reportReasonOptions) ...[
              _ShopReportReasonTile(
                label: option.label,
                icon: option.icon,
                iconColor: option.color,
                iconBgColor: option.bgColor,
                selected: _selectedReason == option.reason,
                onTap: () => setState(() => _selectedReason = option.reason),
              ),
              VGapPx(8),
            ],
            Stack(
              children: [
                TextField(
                  controller: _detailsController,
                  maxLines: 4,
                  maxLength: 500,
                  buildCounter:
                      (
                        _, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) => null,
                  onChanged: (_) => setState(() {}),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Additional details (optional)',
                    hintStyle: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: Icon(
                      LucideIcons.pencil,
                      size: r.sp(18),
                      color: AppColors.textMuted,
                    ),
                    prefixIconConstraints: BoxConstraints(
                      minWidth: r.rw(44),
                      minHeight: r.rh(44),
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(r.radiusLg),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(r.radiusLg),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(r.radiusLg),
                      borderSide: const BorderSide(
                        color: AppColors.inputBorder,
                      ),
                    ),
                    contentPadding: EdgeInsets.fromLTRB(
                      r.rw(12),
                      r.rh(14),
                      r.rw(12),
                      r.rh(28),
                    ),
                  ),
                ),
                Positioned(
                  right: r.rw(12),
                  bottom: r.rh(10),
                  child: Text(
                    '$detailsLength/500',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            VGapPx(16),
            SizedBox(
              width: double.infinity,
              height: r.rh(52),
              child: FilledButton(
                onPressed: _selectedReason == null
                    ? null
                    : () => widget.onSubmit(
                        _selectedReason!,
                        details: _detailsController.text,
                      ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.error.withValues(
                    alpha: 0.35,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                ),
                child: Text(
                  'Submit',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _reportReasonOptions = [
  (
    reason: ShopReportReason.fraud,
    label: 'Fraud',
    icon: LucideIcons.shieldAlert,
    color: AppColors.error,
    bgColor: AppColors.errorBg,
  ),
  (
    reason: ShopReportReason.fakeListing,
    label: 'Fake Listing',
    icon: LucideIcons.drama,
    color: AppColors.categoryFun,
    bgColor: AppColors.categoryFunBg,
  ),
  (
    reason: ShopReportReason.poorService,
    label: 'Poor Service',
    icon: LucideIcons.headset,
    color: AppColors.categoryFood,
    bgColor: AppColors.categoryFoodBg,
  ),
  (
    reason: ShopReportReason.wrongItems,
    label: 'Wrong Items Delivered',
    icon: LucideIcons.package,
    color: AppColors.success,
    bgColor: AppColors.successBg,
  ),
  (
    reason: ShopReportReason.harassment,
    label: 'Harassment',
    icon: LucideIcons.triangleAlert,
    color: AppColors.categoryStay,
    bgColor: AppColors.categoryStayBg,
  ),
  (
    reason: ShopReportReason.other,
    label: 'Other',
    icon: LucideIcons.circleEllipsis,
    color: AppColors.textMuted,
    bgColor: AppColors.background,
  ),
];

class _ShopReportReasonTile extends StatelessWidget {
  const _ShopReportReasonTile({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusLg),
        side: BorderSide(
          color: selected
              ? AppColors.homeNavActive.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(12),
          ),
          child: Row(
            children: [
              Container(
                width: r.rw(40),
                height: r.rw(40),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                child: Icon(icon, size: r.sp(20), color: iconColor),
              ),
              HGapPx(12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _ReportRadioIndicator(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportRadioIndicator extends StatelessWidget {
  const _ReportRadioIndicator({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: r.rw(22),
      height: r.rw(22),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.error : AppColors.border,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: r.rw(10),
                height: r.rw(10),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}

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
