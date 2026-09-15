import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/cache/shop_image_memory_cache.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_provider.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../catalog/domain/catalog_item.dart';
import '../../catalog/presentation/add_edit_item_screen.dart';
import '../../catalog/presentation/catalog_screen.dart';
import '../../dashboard/application/dashboard_provider.dart';
import '../../dashboard/domain/vendor_dashboard.dart';
import '../../growth/presentation/growth_ads_screen.dart';
import '../../bookings/presentation/vendor_bookings_screen.dart';
import '../../jobs/presentation/post_job_screen.dart';
import '../../jobs/presentation/vendor_posted_jobs_screen.dart';
import '../../messages/presentation/messages_screen.dart';
import '../../messages/presentation/conversation_screen.dart';
import '../../messages/domain/message_thread.dart';
import '../../messages/domain/vendor_conversation.dart';
import '../../messages/application/messages_provider.dart';
import '../../notifications/application/push_notifications_provider.dart';
import '../../../core/notifications/vendor_push_navigation.dart';
import '../../orders/application/orders_provider.dart';
import '../../orders/domain/order_details.dart';
import '../../orders/domain/rider_assignment.dart';
import '../../orders/domain/vendor_order.dart';
import '../../orders/domain/vendor_order_api.dart';
import '../../orders/presentation/new_order_request_screen.dart';
import '../../orders/presentation/order_details_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../orders/presentation/payment_claimed_screen.dart';
import '../../onboarding/application/vendor_onboarding_submit.dart';
import '../../onboarding/data/vendor_branding_local_store.dart';
import '../../store/application/operating_hours_provider.dart';
import '../../store/presentation/operating_hours_screen.dart';
import '../../store/presentation/offers_happy_hour_screen.dart';
import '../../store/presentation/payment_fulfillment_screen.dart';
import '../../store/domain/shop_qr.dart';
import '../../store/domain/store_preview_images.dart';
import '../../store/presentation/shop_qr_screen.dart';
import '../../store/presentation/store_screen.dart';
import '../../vendor/data/vendor_profile_local_store.dart';
import '../../vendor/application/vendor_profile_provider.dart';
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
    if (value == null) return 'Your shop';
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'Your shop' : trimmed;
  }

  @override
  ConsumerState<VendorShellScreen> createState() => _VendorShellScreenState();
}

class _VendorShellScreenState extends ConsumerState<VendorShellScreen> {
  late VendorNavItem _selected;
  Timer? _liveDataTimer;
  String? _cycledStatus;

  String _resolvedShopName() {
    final profile = ref.read(myVendorProvider).asData?.value;
    if (profile != null && profile.name.trim().isNotEmpty) {
      return profile.name.trim();
    }
    final cached = ref.read(vendorProfileLocalStoreProvider).loadShopName();
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    return widget.shopName;
  }

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!AppConfig.useApi) return;
      syncPendingVendorBranding(ref).then((_) {
        if (mounted) ref.invalidate(myVendorProvider);
      });
      _startLiveRefresh();
      unawaited(ref.read(vendorMessagesProvider.notifier).startInboxWatch());
      VendorPushNavigation.onTap = _handlePushPayload;
      unawaited(initializeVendorPushNotifications(ref));
    });
  }

  Future<void> _handlePushPayload(Map<String, String> payload) async {
    final type = payload['type']?.trim();
    final orderId = payload['orderId']?.trim();
    if (type == 'new_order' || (orderId != null && orderId.isNotEmpty)) {
      if (orderId == null || orderId.isEmpty) {
        _selectTab(VendorNavItem.orders);
        return;
      }
      _selectTab(VendorNavItem.orders);
      try {
        final detail =
            await ref.read(ordersProvider.notifier).loadOrderDetail(orderId);
        if (!mounted) return;
        await _openOrder(detail.summary.toVendorOrder());
      } on Object {
        if (!mounted) return;
        _selectTab(VendorNavItem.orders);
      }
      return;
    }

    final screen = payload['screen']?.trim().toLowerCase();
    switch (screen) {
      case 'messages':
        _selectTab(VendorNavItem.messages);
      case 'dashboard':
        _selectTab(VendorNavItem.dashboard);
      case 'orders':
      default:
        _selectTab(VendorNavItem.orders);
    }
  }

  void _startLiveRefresh() {
    _liveDataTimer?.cancel();
    if (!AppConfig.useApi) return;
    _liveDataTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      ref.invalidate(ordersProvider);
      if (_selected == VendorNavItem.dashboard) {
        ref.invalidate(dashboardProvider);
      }
    });
  }

  @override
  void dispose() {
    VendorPushNavigation.onTap = null;
    _liveDataTimer?.cancel();
    super.dispose();
  }

  void _selectTab(VendorNavItem item) {
    if (_selected == item) return;
    setState(() => _selected = item);
    if (!AppConfig.useApi) return;
    if (item == VendorNavItem.dashboard) {
      ref.invalidate(dashboardProvider);
    }
    if (item == VendorNavItem.orders) {
      ref.invalidate(ordersProvider);
    }
    if (item == VendorNavItem.messages) {
      unawaited(ref.read(vendorMessagesProvider.notifier).refresh());
      unawaited(ref.read(vendorMessagesProvider.notifier).startInboxWatch());
    } else {
      unawaited(ref.read(vendorMessagesProvider.notifier).stopInboxWatch());
    }
  }

  void _refreshDashboard() {
    if (!AppConfig.useApi) return;
    ref.invalidate(dashboardProvider);
    ref.invalidate(ordersProvider);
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

    VendorConversation? conversation;
    if (AppConfig.useApi) {
      try {
        conversation = await ref
            .read(vendorMessagesProvider.notifier)
            .loadConversation(thread.id);
        await ref.read(vendorMessagesProvider.notifier).markRead(thread.id);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open conversation: $error'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ConversationScreen(
          thread: thread,
          initialConversation: conversation,
        ),
      ),
    );
  }

  Future<void> _openOperatingHours() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const OperatingHoursScreen()),
    );
  }

  Future<void> _cycleOnlineStatus() async {
    final profile = ref.read(myVendorProvider).asData?.value;
    final current = _cycledStatus ?? profile?.operationalStatus ?? 'CLOSED';
    final next = switch (current) {
      'OPEN' => 'BUSY',
      'BUSY' => 'CLOSED',
      _ => 'OPEN',
    };
    setState(() => _cycledStatus = next);
    await ref
        .read(operatingHoursProvider.notifier)
        .setManualAvailability(next == 'OPEN');
    if (AppConfig.useApi) {
      try {
        await ref.read(vendorProfileProvider.notifier).setStatus(next);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  Future<void> _openDashboardOrder(VendorRecentOrder recentOrder) async {
    if (recentOrder.orderId.isEmpty) {
      _selectTab(VendorNavItem.orders);
      return;
    }

    final existing =
        ref.read(ordersProvider.notifier).findOrderByNumber(recentOrder.orderNumber);
    if (existing != null) {
      await _openOrder(existing);
      return;
    }

    try {
      final detail = await ref
          .read(ordersProvider.notifier)
          .loadOrderDetail(recentOrder.orderId);
      await _openOrder(detail.summary.toVendorOrder());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _openPostJob() async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PostJobScreen()),
    );
    if (!mounted || posted != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Job published for nearby customers')),
    );
  }

  Future<void> _openPostedJobs() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const VendorPostedJobsScreen()),
    );
  }

  Future<void> _openBookings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const VendorBookingsScreen()),
    );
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

  Future<void> _openPaymentFulfillment() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const PaymentFulfillmentScreen()),
    );
  }

  Future<void> _openStoreProfileQr() async {
    final profile = ref.read(myVendorProvider).asData?.value;
    final shopId = profile?.nazdikwalaId ??
        (AppConfig.useApi ? '' : ShopQrPreviewData.shopId);
    final shopName = profile != null && profile.name.trim().isNotEmpty
        ? profile.name.trim()
        : _resolvedShopName();
    if (shopId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Shop ID is not available yet. Complete shop setup first.',
          ),
        ),
      );
      return;
    }

    final qrPayload = ShopQr.payloadForShopId(shopId);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ShopQrScreen(
          shopQr: ShopQr(
            shopName: shopName,
            shopId: shopId,
            qrPayload: qrPayload,
          ),
          onShare: () async {
            await Clipboard.setData(
              ClipboardData(text: qrPayload),
            );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Shop link copied to clipboard'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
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
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await unregisterVendorPushNotifications(ref);
              await ref.read(authRepositoryProvider).logout();
              await ref.read(vendorProfileLocalStoreProvider).clear();
              ShopImageMemoryCache.clear();
              ref.invalidate(authSessionProvider);
              ref.invalidate(myVendorProvider);
              if (!mounted) return;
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
        _openPaymentFulfillment();
      case StoreMenuItem.bookings:
        _openBookings();
      case StoreMenuItem.postJob:
        _openPostJob();
      case StoreMenuItem.postedJobs:
        _openPostedJobs();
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

  Future<void> _openAddEditItem({CatalogItem? item}) async {
    final result = await Navigator.of(context).push<CatalogItem>(
      MaterialPageRoute(
        builder: (_) => AddEditItemScreen(
          initialItem: item,
          onSearchMaster: AppConfig.useApi
              ? (query) =>
                    ref.read(catalogRepositoryProvider).searchMaster(query)
              : null,
          onEnhancePhoto: AppConfig.useApi
              ? (path) async {
                  try {
                    final uploader = ref.read(mediaUploadServiceProvider);
                    final uploaded = await uploader.uploadImage(
                      filePath: path,
                      purpose: 'product_image',
                    );
                    await uploader.enhanceImage(uploaded.assetId);
                    if (!mounted) return null;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Photo enhanced')),
                    );
                    return null;
                  } on Object catch (error) {
                    if (!mounted) return null;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                    return null;
                  }
                }
              : null,
        ),
      ),
    );
    if (!mounted || result == null) return;
    try {
      await ref.read(catalogProvider.notifier).saveItem(result);
      _refreshDashboard();
      _selectTab(VendorNavItem.catalog);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<OrderDetails> _confirmPaymentForDetails(OrderDetails details) async {
    final orderId = details.orderId;
    if (orderId == null || orderId.isEmpty) {
      throw StateError('Order id is required to confirm payment');
    }
    return ref.read(ordersProvider.notifier).confirmPaymentForOrder(
          orderId,
          received: true,
        );
  }

  Future<OrderDetails> _denyPaymentForDetails(OrderDetails details) async {
    final orderId = details.orderId;
    if (orderId == null || orderId.isEmpty) {
      throw StateError('Order id is required to deny payment');
    }
    return ref.read(ordersProvider.notifier).confirmPaymentForOrder(
          orderId,
          received: false,
        );
  }

  Widget _buildOrderDetailsScreen({
    required VendorOrder order,
    required OrderDetails details,
  }) {
    return OrderDetailsScreen(
      details: details,
      onMarkReadyForPickup: (current) => _advanceOrderStatus(
        order,
        toStatus: current.markReadyApiStatus!,
      ),
      onMarkOutForDelivery: (current, rider) => _advanceOrderStatus(
        order,
        toStatus: 'DELIVERED',
        rider: rider,
      ),
      onConfirmPaymentReceived: _confirmPaymentForDetails,
      onDenyPayment: _denyPaymentForDetails,
      onAssignPlatformDelivery: (current) {
        final orderId = current.orderId;
        if (orderId == null || orderId.isEmpty) {
          throw StateError('Order id is required');
        }
        return ref.read(ordersProvider.notifier).assignPlatformDelivery(orderId);
      },
      onConfirmDirectUpiRefund: (current) {
        final orderId = current.orderId;
        if (orderId == null || orderId.isEmpty) {
          throw StateError('Order id is required');
        }
        return ref.read(ordersProvider.notifier).confirmDirectUpiRefund(orderId);
      },
    );
  }

  Future<void> _pushPaymentClaimedScreen(VendorOrderApiDetail accepted) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentClaimedScreen(
          claim: accepted.toPaymentClaim(),
          onPaymentReceived: () async {
            try {
              await ref.read(ordersProvider.notifier).confirmPaymentForOrder(
                    accepted.summary.id,
                    received: true,
                  );
            } catch (error) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(error.toString())),
              );
              return;
            }
            if (!mounted) return;
            Navigator.of(context).pop();
            _refreshDashboard();
          },
          onPaymentNotReceived: () async {
            try {
              await ref.read(ordersProvider.notifier).confirmPaymentForOrder(
                    accepted.summary.id,
                    received: false,
                  );
            } catch (error) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(error.toString())),
              );
              return;
            }
            if (mounted) {
              Navigator.of(context).pop();
              _refreshDashboard();
            }
          },
        ),
      ),
    );
  }

  Future<void> _navigateAfterAccept(
    VendorOrder order,
    VendorOrderApiDetail accepted,
  ) async {
    _refreshDashboard();
    if (!mounted) return;

    if (accepted.needsVendorPaymentConfirmation) {
      await _pushPaymentClaimedScreen(accepted);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _buildOrderDetailsScreen(
          order: accepted.summary.toVendorOrder(),
          details: accepted.toOrderDetails(),
        ),
      ),
    );
  }

  Future<void> _openOrder(VendorOrder order) async {
    if (order.status == VendorListOrderStatus.pending) {
      try {
        final orderId =
            await ref.read(ordersProvider.notifier).resolveOrderId(order);
        final detail =
            await ref.read(ordersProvider.notifier).loadOrderDetail(orderId);
        if (!mounted) return;
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (routeContext) => NewOrderRequestScreen(
              request: detail.toNewOrderRequest(),
              onReject: () async {
                await ref
                    .read(ordersProvider.notifier)
                    .rejectOrder(order);
                if (routeContext.mounted) {
                  Navigator.of(routeContext).pop();
                }
              },
              onAccept: () async {
                final accepted =
                    await ref.read(ordersProvider.notifier).acceptOrder(order);
                if (!routeContext.mounted) return;
                if (accepted.needsVendorPaymentConfirmation) {
                  await Navigator.of(routeContext).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => PaymentClaimedScreen(
                        claim: accepted.toPaymentClaim(),
                        onPaymentReceived: () async {
                          try {
                            await ref
                                .read(ordersProvider.notifier)
                                .confirmPaymentForOrder(
                                  accepted.summary.id,
                                  received: true,
                                );
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())),
                            );
                            return;
                          }
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute<void>(
                              builder: (_) => VendorShellScreen(
                                shopName: _resolvedShopName(),
                                initialTab: VendorNavItem.dashboard,
                              ),
                            ),
                            (_) => false,
                          );
                        },
                        onPaymentNotReceived: () async {
                          try {
                            await ref
                                .read(ordersProvider.notifier)
                                .confirmPaymentForOrder(
                                  accepted.summary.id,
                                  received: false,
                                );
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())),
                            );
                            return;
                          }
                          if (routeContext.mounted) {
                            Navigator.of(routeContext).pop();
                          }
                        },
                      ),
                    ),
                  );
                  return;
                }

                await Navigator.of(routeContext).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => _buildOrderDetailsScreen(
                      order: accepted.summary.toVendorOrder(),
                      details: accepted.toOrderDetails(),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
      return;
    }

    try {
      final details =
          await ref.read(ordersProvider.notifier).orderDetailsFor(order);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _buildOrderDetailsScreen(
            order: order,
            details: details,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<OrderDetails> _advanceOrderStatus(
    VendorOrder order, {
    required String toStatus,
    RiderAssignment? rider,
  }) async {
    if (rider != null) {
      await ref.read(ordersProvider.notifier).updateRider(
            order,
            riderName: rider.name,
            riderPhone: rider.contactNumber,
          );
    }
    final detail = await ref
        .read(ordersProvider.notifier)
        .updateOrderStatus(order, toStatus);
    return detail.toOrderDetails();
  }

  Future<void> _acceptOrder(VendorOrder order) async {
    try {
      final accepted =
          await ref.read(ordersProvider.notifier).acceptOrder(order);
      await _navigateAfterAccept(order, accepted);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesBadgeCount = ref.watch(vendorMessagesUnreadBadgeProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: _buildBody(),
        bottomNavigationBar: VendorBottomNav(
          selected: _selected,
          messagesBadgeCount: messagesBadgeCount,
          onItemSelected: _selectTab,
        ),
      ),
    );
  }

  Widget _buildBody() {
    final hours = ref.watch(operatingHoursProvider);
    final profile = ref.watch(myVendorProvider).asData?.value;
    final brandingPaths = ref.watch(vendorBrandingPathsProvider).asData?.value;
    final ownerPhoto = pickBrandingImage(
      apiUrl: profile?.imageUrl,
      localPath: brandingPaths?.profileImagePath,
      fallbackAsset: StorePreviewImages.ownerProfile,
    )!;
    final bannerImage = pickBrandingImage(
      apiUrl: profile?.coverImageUrl,
      localPath: brandingPaths?.coverImagePath,
      fallbackAsset: StorePreviewImages.shopBanner,
    )!;
    final isOnline = AppConfig.useApi
        ? (profile?.isOpen ?? hours.isEffectivelyOnline())
        : hours.isEffectivelyOnline();
    final operationalStatus = _cycledStatus ??
        profile?.operationalStatus ??
        (isOnline ? 'OPEN' : 'CLOSED');
    final shopName = profile != null && profile.name.trim().isNotEmpty
        ? profile.name.trim()
        : _resolvedShopName();
    final shopId = profile?.nazdikwalaId ??
        (AppConfig.useApi ? '' : ShopQrPreviewData.shopId);
    final catalogAsync = ref.watch(catalogProvider);
    final ordersAsync = ref.watch(ordersProvider);
    final dashboardAsync = ref.watch(dashboardProvider);

    switch (_selected) {
      case VendorNavItem.dashboard:
        return dashboardAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Could not load dashboard',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () =>
                        ref.invalidate(dashboardProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (dashboard) => VendorDashboardScreen(
            shopName: shopName,
            ownerPhotoUrl: ownerPhoto,
            isOnline: isOnline,
            operationalStatus: operationalStatus,
            pendingRequestCount: dashboard.pendingRequestCount,
            nextExpiryLabel: dashboard.nextExpiryLabel,
            nextExpiryAt: dashboard.nextExpiryAt,
            todaysSales: dashboard.todaysSales,
            ordersToday: dashboard.ordersToday,
            catalogViews: dashboard.catalogViews,
            adSpend: dashboard.adSpend,
            recentOrders: dashboard.recentOrders
                .map(_mapDashboardOrder)
                .toList(growable: false),
            onOnlineToggle: _cycleOnlineStatus,
            onReviewOrders: () => _selectTab(VendorNavItem.orders),
            onSeeAllOrders: () => _selectTab(VendorNavItem.orders),
            onAddProduct: () => _openAddEditItem(),
            onBuyAd: _openGrowthAds,
            onTimings: _openOperatingHours,
            onOrderTap: _openDashboardOrder,
          ),
        );
      case VendorNavItem.orders:
        return ordersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Could not load orders',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.invalidate(ordersProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (orders) => OrdersScreen(
            pendingOrders: orders.pending,
            activeOrders: orders.active,
            completedOrders: orders.completed,
            onOrderTap: _openOrder,
            onAcceptOrder: _acceptOrder,
          ),
        );
      case VendorNavItem.catalog:
        return catalogAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => CatalogScreen(
            onAddTap: () => _openAddEditItem(),
            onItemTap: (item) => _openAddEditItem(item: item),
            onAvailabilityChanged: (id, isAvailable) {
              ref.read(catalogProvider.notifier).setAvailability(id, isAvailable);
            },
          ),
          data: (items) => CatalogScreen(
            items: items,
            onAddTap: () => _openAddEditItem(),
            onItemTap: (item) => _openAddEditItem(item: item),
            onAvailabilityChanged: (id, isAvailable) {
              ref.read(catalogProvider.notifier).setAvailability(id, isAvailable);
            },
          ),
        );
      case VendorNavItem.messages:
        return ref.watch(vendorMessagesProvider).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => MessagesScreen(onThreadTap: _openThread),
          data: (state) => MessagesScreen(
            threads: state.threads,
            onThreadTap: _openThread,
          ),
        );
      case VendorNavItem.store:
        return StoreScreen(
          shopName: shopName,
          shopId: shopId.isEmpty && !AppConfig.useApi
              ? ShopQrPreviewData.shopId
              : shopId,
          isVerified: profile?.isVerified ?? !AppConfig.useApi,
          bannerImage: bannerImage,
          ownerPhotoImage: ownerPhoto,
          onMenuItemTap: _onStoreMenuItemTap,
        );
    }
  }

  VendorRecentOrder _mapDashboardOrder(VendorDashboardRecentOrder order) {
    return VendorRecentOrder(
      orderId: order.orderId,
      customerName: order.customerName,
      customerPhotoUrl: order.customerPhotoUrl,
      orderNumber: order.orderNumber,
      itemCount: order.itemCount,
      status: switch (order.status) {
        VendorDashboardOrderStatus.pending => VendorOrderStatus.pending,
        VendorDashboardOrderStatus.preparing => VendorOrderStatus.preparing,
        VendorDashboardOrderStatus.delivered => VendorOrderStatus.delivered,
      },
    );
  }
}
