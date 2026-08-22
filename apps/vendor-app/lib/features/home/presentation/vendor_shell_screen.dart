import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../catalog/domain/catalog_item.dart';
import '../../catalog/presentation/add_edit_item_screen.dart';
import '../../catalog/presentation/catalog_screen.dart';
import '../../growth/presentation/growth_ads_screen.dart';
import '../../messages/presentation/messages_screen.dart';
import '../../messages/presentation/conversation_screen.dart';
import '../../messages/domain/message_thread.dart';
import '../../orders/domain/new_order_request.dart';
import '../../orders/domain/order_details.dart';
import '../../orders/domain/payment_claim.dart';
import '../../orders/domain/vendor_order.dart';
import '../../orders/presentation/new_order_request_screen.dart';
import '../../orders/presentation/order_details_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../orders/presentation/payment_claimed_screen.dart';
import '../../store/application/operating_hours_provider.dart';
import '../../store/presentation/operating_hours_screen.dart';
import '../../store/presentation/offers_happy_hour_screen.dart';
import '../../store/domain/shop_qr.dart';
import '../../store/presentation/shop_qr_screen.dart';
import '../../store/presentation/store_screen.dart';
import 'vendor_dashboard_screen.dart';
import 'widgets/vendor_bottom_nav.dart';

class VendorShellScreen extends ConsumerStatefulWidget {
  VendorShellScreen({
    super.key,
    String? shopName,
    this.isOnline = true,
    this.initialTab = VendorNavItem.dashboard,
  }) : shopName = _normalizeShopName(shopName);

  final String shopName;
  final bool isOnline;
  final VendorNavItem initialTab;

  static String _normalizeShopName(String? value) {
    if (value == null) return 'Sharma General Store';
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'Your shop' : trimmed;
  }

  @override
  ConsumerState<VendorShellScreen> createState() => _VendorShellScreenState();
}

class _VendorShellScreenState extends ConsumerState<VendorShellScreen> {
  late VendorNavItem _selected;
  late List<CatalogItem> _catalogItems;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTab;
    _catalogItems = List<CatalogItem>.of(CatalogPreviewData.items);
  }

  void _selectTab(VendorNavItem item) {
    if (_selected == item) return;
    setState(() => _selected = item);
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openThread(MessageThread thread) async {
    if (thread.kind == MessageThreadKind.systemAlert) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(thread.preview),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ConversationScreen(thread: thread)),
    );
  }

  Future<void> _openOperatingHours() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const OperatingHoursScreen()),
    );
  }

  Future<void> _toggleOnlineStatus() async {
    final hours = ref.read(operatingHoursProvider);
    final nextOnline = !hours.isEffectivelyOnline();
    await ref
        .read(operatingHoursProvider.notifier)
        .setManualAvailability(nextOnline);
  }

  Future<void> _openGrowthAds() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const GrowthAdsScreen()));
  }

  Future<void> _openOffersHappyHour() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const OffersHappyHourScreen()),
    );
  }

  Future<void> _openStoreProfileQr() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ShopQrScreen(
          shopQr: ShopQr(
            shopName: widget.shopName,
            shopId: ShopQrPreviewData.shopId,
            qrPayload: ShopQr.payloadForShopId(ShopQrPreviewData.shopId),
          ),
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again to access your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                (_) => false,
              );
            },
            child: const Text(
              'Log out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  void _onStoreMenuItemTap(StoreMenuItem item) {
    switch (item) {
      case StoreMenuItem.operatingHours:
        _openOperatingHours();
      case StoreMenuItem.paymentFulfillment:
        _showComingSoon('Payment & Fulfillment');
      case StoreMenuItem.growthAds:
        _openGrowthAds();
      case StoreMenuItem.offersHappyHour:
        _openOffersHappyHour();
      case StoreMenuItem.storeProfileQr:
        _openStoreProfileQr();
      case StoreMenuItem.logout:
        _confirmLogout();
    }
  }

  void _upsertCatalogItem(CatalogItem item) {
    setState(() {
      final index = _catalogItems.indexWhere((entry) => entry.id == item.id);
      if (index >= 0) {
        _catalogItems = [
          for (var i = 0; i < _catalogItems.length; i++)
            if (i == index) item else _catalogItems[i],
        ];
      } else {
        _catalogItems = [item, ..._catalogItems];
      }
    });
  }

  Future<void> _openAddEditItem({CatalogItem? item}) async {
    final result = await Navigator.of(context).push<CatalogItem>(
      MaterialPageRoute(builder: (_) => AddEditItemScreen(initialItem: item)),
    );
    if (!mounted || result == null) return;
    _selectTab(VendorNavItem.catalog);
    _upsertCatalogItem(result);
  }

  void _openOrder(VendorOrder order) {
    if (order.status == VendorListOrderStatus.pending) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (routeContext) => NewOrderRequestScreen(
            onReject: () => Navigator.of(routeContext).pop(),
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OrderDetailsScreen(details: OrderDetails.forListOrder(order)),
      ),
    );
  }

  void _acceptOrder(VendorOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentClaimedScreen(
          claim: PaymentClaim.fromOrderRequest(NewOrderRequest.preview),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: _buildBody(),
        bottomNavigationBar: VendorBottomNav(
          selected: _selected,
          onItemSelected: _selectTab,
        ),
      ),
    );
  }

  Widget _buildBody() {
    final hours = ref.watch(operatingHoursProvider);
    final isOnline = hours.isEffectivelyOnline();

    switch (_selected) {
      case VendorNavItem.dashboard:
        return VendorDashboardScreen(
          shopName: widget.shopName,
          isOnline: isOnline,
          onOnlineToggle: _toggleOnlineStatus,
          onReviewOrders: () => _selectTab(VendorNavItem.orders),
          onSeeAllOrders: () => _selectTab(VendorNavItem.orders),
          onAddProduct: () => _openAddEditItem(),
          onBuyAd: _openGrowthAds,
          onTimings: _openOperatingHours,
          onOrderTap: (_) => _selectTab(VendorNavItem.orders),
        );
      case VendorNavItem.orders:
        return OrdersScreen(
          onOrderTap: _openOrder,
          onAcceptOrder: _acceptOrder,
        );
      case VendorNavItem.catalog:
        return CatalogScreen(
          items: _catalogItems,
          onAddTap: () => _openAddEditItem(),
          onItemTap: (item) => _openAddEditItem(item: item),
          onAvailabilityChanged: (id, isAvailable) {
            setState(() {
              _catalogItems = [
                for (final item in _catalogItems)
                  if (item.id == id)
                    item.copyWith(isAvailable: isAvailable)
                  else
                    item,
              ];
            });
          },
        );
      case VendorNavItem.messages:
        return MessagesScreen(onThreadTap: _openThread);
      case VendorNavItem.store:
        return StoreScreen(
          shopName: widget.shopName,
          shopId: ShopQrPreviewData.shopId,
          onMenuItemTap: _onStoreMenuItemTap,
        );
    }
  }
}
