import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/cache/shop_image_memory_cache.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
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
import '../../orders/presentation/new_order_request_screen.dart';
import '../../orders/presentation/order_details_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../orders/presentation/payment_claimed_screen.dart';
import '../../onboarding/application/vendor_onboarding_submit.dart';
import '../../onboarding/data/shop_photo_picker_service.dart';
import '../../onboarding/data/vendor_branding_local_store.dart';
import '../../onboarding/domain/store_banner_image.dart';
import '../../onboarding/presentation/shop_photo_crop_screen.dart';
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
  bool _updatingBranding = false;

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
      syncPendingVendorBranding(ref);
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
        final detail = await ref
            .read(ordersProvider.notifier)
            .loadOrderDetail(orderId);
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
      switch (_selected) {
        case VendorNavItem.orders:
          unawaited(ref.read(ordersProvider.notifier).refresh());
        case VendorNavItem.dashboard:
          ref.invalidate(dashboardProvider);
        case VendorNavItem.catalog:
          unawaited(ref.read(catalogProvider.notifier).refresh());
        case VendorNavItem.messages:
        case VendorNavItem.store:
          break;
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
    if (item == VendorNavItem.messages) {
      unawaited(ref.read(vendorMessagesProvider.notifier).refresh());
      unawaited(ref.read(vendorMessagesProvider.notifier).startInboxWatch());
    } else {
      unawaited(ref.read(vendorMessagesProvider.notifier).stopInboxWatch());
    }
    if (item == VendorNavItem.dashboard) {
      ref.invalidate(dashboardProvider);
    } else if (item == VendorNavItem.orders) {
      unawaited(ref.read(ordersProvider.notifier).refresh());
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _openDashboardOrder(VendorRecentOrder recentOrder) async {
    if (recentOrder.orderId.isEmpty) {
      _selectTab(VendorNavItem.orders);
      return;
    }

    final existing = ref
        .read(ordersProvider.notifier)
        .findOrderByNumber(recentOrder.orderNumber);
    await _openOrder(
      existing ??
          VendorOrder(
            id: recentOrder.orderId,
            orderNumber: recentOrder.orderNumber.startsWith('#')
                ? recentOrder.orderNumber
                : '#${recentOrder.orderNumber}',
            customerName: recentOrder.customerName,
            customerPhotoUrl: recentOrder.customerPhotoUrl,
            itemCount: recentOrder.itemCount,
            totalLabel: '',
            status: _listStatusFromDashboard(recentOrder.status),
            deliveryType: recentOrder.fulfillmentType == 'SELF_PICKUP'
                ? VendorOrderDeliveryType.pickup
                : VendorOrderDeliveryType.delivery,
            fulfillmentType: recentOrder.fulfillmentType,
          ),
    );
  }

  Future<void> _openPostJob() async {
    final posted = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PostJobScreen()));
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
    final shopId =
        profile?.nazdikwalaId ??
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
            await Clipboard.setData(ClipboardData(text: qrPayload));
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

  Future<void> _editStoreBranding(VendorBrandingSlot slot) async {
    if (_updatingBranding) return;
    final source = await showStorePhotoSourceSheet(
      context,
      title: slot == VendorBrandingSlot.cover
          ? 'Change store banner'
          : 'Change profile photo',
    );
    if (!mounted || source == null) return;

    setState(() => _updatingBranding = true);
    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(
            source == StorePhotoSource.camera
                ? ShopPhotoPickSource.camera
                : ShopPhotoPickSource.gallery,
          );
      if (!mounted || picked == null) return;

      var path = picked;
      if (slot == VendorBrandingSlot.cover) {
        final bytes = await File(picked).length();
        if (!mounted) return;
        if (bytes > StoreBannerImage.maxBytes) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Banner must be 5 MB or smaller.')),
          );
          return;
        }
      } else {
        final cropped = await Navigator.of(context).push<String>(
          MaterialPageRoute(
            builder: (_) => ShopPhotoCropScreen(sourcePath: picked),
          ),
        );
        if (!mounted || cropped == null) return;
        path = cropped;
      }

      await saveVendorBrandingImage(ref, slot: slot, filePath: path);
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _updatingBranding = false);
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
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<OrderDetails> _confirmPaymentForDetails(OrderDetails details) async {
    final orderId = details.orderId;
    if (orderId == null || orderId.isEmpty) {
      throw StateError('Order id is required to confirm payment');
    }
    return ref
        .read(ordersProvider.notifier)
        .confirmPaymentForOrder(orderId, received: true);
  }

  Future<OrderDetails> _denyPaymentForDetails(OrderDetails details) async {
    final orderId = details.orderId;
    if (orderId == null || orderId.isEmpty) {
      throw StateError('Order id is required to deny payment');
    }
    return ref
        .read(ordersProvider.notifier)
        .confirmPaymentForOrder(orderId, received: false);
  }

  Widget _buildOrderDetailsScreen({
    required VendorOrder order,
    required OrderDetails details,
    Future<OrderDetails> Function()? detailsLoader,
  }) {
    return OrderDetailsScreen(
      details: details,
      detailsLoader: detailsLoader,
      onMarkReadyForPickup: (current) =>
          _advanceOrderStatus(order, toStatus: current.markReadyApiStatus!),
      onMarkOutForDelivery: (current, rider) =>
          _advanceOrderStatus(order, toStatus: 'DELIVERED', rider: rider),
      onConfirmPaymentReceived: _confirmPaymentForDetails,
      onDenyPayment: _denyPaymentForDetails,
      onAssignPlatformDelivery: (current) {
        final orderId = current.orderId;
        if (orderId == null || orderId.isEmpty) {
          throw StateError('Order id is required');
        }
        return ref
            .read(ordersProvider.notifier)
            .assignPlatformDelivery(orderId);
      },
      onConfirmDirectUpiRefund: (current) {
        final orderId = current.orderId;
        if (orderId == null || orderId.isEmpty) {
          throw StateError('Order id is required');
        }
        return ref
            .read(ordersProvider.notifier)
            .confirmDirectUpiRefund(orderId);
      },
    );
  }

  Future<void> _openOrder(VendorOrder order) async {
    if (order.status == VendorListOrderStatus.pending) {
      final notifier = ref.read(ordersProvider.notifier);
      var showedLoading = false;
      try {
        final cachedId = order.id?.trim();
        final cached = cachedId == null || cachedId.isEmpty
            ? null
            : notifier.peekOrderDetail(cachedId);
        if (cached == null && AppConfig.useApi) {
          showedLoading = true;
          unawaited(
            showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator()),
            ),
          );
        }
        final orderId = await notifier.resolveOrderId(order);
        final detail = cached ?? await notifier.loadOrderDetail(orderId);
        if (showedLoading && mounted) {
          Navigator.of(context, rootNavigator: true).pop();
          showedLoading = false;
        }
        if (!mounted) return;
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (routeContext) => NewOrderRequestScreen(
              request: detail.toNewOrderRequest(),
              onExpired: () {
                _refreshDashboard();
                if (routeContext.mounted) {
                  Navigator.of(routeContext).pop();
                }
              },
              onReject: () async {
                await ref.read(ordersProvider.notifier).rejectOrder(order);
                if (routeContext.mounted) {
                  Navigator.of(routeContext).pop();
                }
              },
              onAccept: (deliveryFeeMinor) async {
                final accepted = await ref
                    .read(ordersProvider.notifier)
                    .acceptOrder(order, deliveryFeeMinor: deliveryFeeMinor);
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
        if (showedLoading && mounted) {
          Navigator.of(context, rootNavigator: true).pop();
        }
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return;
    }

    final notifier = ref.read(ordersProvider.notifier);
    final orderId = order.id?.trim();
    final cached = orderId == null || orderId.isEmpty
        ? null
        : notifier.peekOrderDetail(orderId);
    final initial = cached?.toOrderDetails() ?? OrderDetails.fromVendorOrder(order);
    final hydrate = notifier.orderDetailsFor(order);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _buildOrderDetailsScreen(
          order: order,
          details: initial,
          detailsLoader: () => hydrate,
        ),
      ),
    );
  }

  Future<OrderDetails> _advanceOrderStatus(
    VendorOrder order, {
    required String toStatus,
    RiderAssignment? rider,
  }) async {
    if (rider != null) {
      await ref
          .read(ordersProvider.notifier)
          .updateRider(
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
      fallbackAsset: AppConfig.useApi ? null : StorePreviewImages.ownerProfile,
    );
    final bannerImage = pickBrandingImage(
      apiUrl: profile?.coverImageUrl,
      localPath: brandingPaths?.coverImagePath,
      fallbackAsset: AppConfig.useApi ? null : StorePreviewImages.shopBanner,
    );
    final isOnline = AppConfig.useApi
        ? (profile?.isOpen ?? hours.isEffectivelyOnline())
        : hours.isEffectivelyOnline();
    final operationalStatus =
        _cycledStatus ??
        profile?.operationalStatus ??
        (isOnline ? 'OPEN' : 'CLOSED');
    final shopName = profile != null && profile.name.trim().isNotEmpty
        ? profile.name.trim()
        : _resolvedShopName();
    final shopId =
        profile?.nazdikwalaId ??
        (AppConfig.useApi ? '' : ShopQrPreviewData.shopId);
    final catalogAsync = _selected == VendorNavItem.catalog
        ? ref.watch(catalogProvider)
        : const AsyncValue<List<CatalogItem>>.loading();
    final ordersAsync = _selected == VendorNavItem.orders
        ? ref.watch(ordersProvider)
        : const AsyncValue<VendorOrdersState>.loading();
    final dashboardAsync = _selected == VendorNavItem.dashboard
        ? ref.watch(dashboardProvider)
        : const AsyncValue<VendorDashboard>.loading();

    switch (_selected) {
      case VendorNavItem.dashboard:
        return dashboardAsync.when(
          skipLoadingOnReload: true,
          loading: () => const _DashboardSkeleton(),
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
                    onPressed: () => ref.invalidate(dashboardProvider),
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
            onExpiryElapsed: _refreshDashboard,
            onSeeAllOrders: () => _selectTab(VendorNavItem.orders),
            onAddProduct: () => _openAddEditItem(),
            onBuyAd: _openGrowthAds,
            onTimings: _openOperatingHours,
            onOrderTap: _openDashboardOrder,
          ),
        );
      case VendorNavItem.orders:
        return ordersAsync.when(
          skipLoadingOnReload: true,
          loading: () => const _OrdersTabSkeleton(),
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
            onAcceptOrder: _openOrder,
            onAcceptWindowElapsed: _refreshDashboard,
          ),
        );
      case VendorNavItem.catalog:
        return catalogAsync.when(
          skipLoadingOnReload: true,
          loading: () => const _CatalogTabSkeleton(),
          error: (error, _) => CatalogScreen(
            onAddTap: () => _openAddEditItem(),
            onItemTap: (item) => _openAddEditItem(item: item),
            onAvailabilityChanged: (id, isAvailable) {
              ref
                  .read(catalogProvider.notifier)
                  .setAvailability(id, isAvailable);
            },
          ),
          data: (items) => CatalogScreen(
            items: items,
            onAddTap: () => _openAddEditItem(),
            onItemTap: (item) => _openAddEditItem(item: item),
            onAvailabilityChanged: (id, isAvailable) {
              ref
                  .read(catalogProvider.notifier)
                  .setAvailability(id, isAvailable);
            },
          ),
        );
      case VendorNavItem.messages:
        return ref
            .watch(vendorMessagesProvider)
            .when(
              skipLoadingOnReload: true,
              loading: () => const _MessagesTabSkeleton(),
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
          bannerImage: bannerImage ?? '',
          ownerPhotoImage: ownerPhoto ?? '',
          onMenuItemTap: _onStoreMenuItemTap,
          onEditBanner: () => _editStoreBranding(VendorBrandingSlot.cover),
          onEditOwnerPhoto: () =>
              _editStoreBranding(VendorBrandingSlot.profile),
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
        VendorDashboardOrderStatus.notAccepted => VendorOrderStatus.notAccepted,
        VendorDashboardOrderStatus.cancelled => VendorOrderStatus.cancelled,
        VendorDashboardOrderStatus.rejected => VendorOrderStatus.rejected,
      },
      fulfillmentType: order.fulfillmentType,
    );
  }

  VendorListOrderStatus _listStatusFromDashboard(VendorOrderStatus status) {
    return switch (status) {
      VendorOrderStatus.pending => VendorListOrderStatus.pending,
      VendorOrderStatus.preparing => VendorListOrderStatus.preparing,
      VendorOrderStatus.delivered => VendorListOrderStatus.delivered,
      VendorOrderStatus.notAccepted => VendorListOrderStatus.notAccepted,
      VendorOrderStatus.cancelled => VendorListOrderStatus.cancelled,
      VendorOrderStatus.rejected => VendorListOrderStatus.rejected,
    };
  }
}

// ── Skeleton Pulse (repeating fade animation, mirrors customer app _HomePulse) ─

class _SkeletonPulse extends StatefulWidget {
  const _SkeletonPulse({required this.child});

  final Widget child;

  @override
  State<_SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<_SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: widget.child,
    );
  }
}

// ── Skeleton primitives ────────────────────────────────────────────────────────

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({
    required this.height,
    this.width = double.infinity,
    this.radius = 6,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(height: height, width: width),
    );
  }
}

class _SkeletonCircle extends StatelessWidget {
  const _SkeletonCircle({required this.size, this.color = AppColors.border});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: SizedBox(width: size, height: size),
    );
  }
}

// ── Dashboard skeleton ─────────────────────────────────────────────────────────

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;

    return _SkeletonPulse(
      child: ColoredBox(
        color: AppColors.background,
        child: Column(
          children: [
            // Dark header — mirrors _DashboardHeader shape
            Container(
              width: double.infinity,
              color: AppColors.vendorDark,
              padding: r.screenInsets(
                top: topInset + r.rh(14),
                bottom: r.rh(18),
              ),
              child: Row(
                children: [
                  _SkeletonCircle(
                    size: r.rw(44),
                    color: AppColors.vendorDarkCard,
                  ),
                  SizedBox(width: r.rw(12)),
                  Expanded(child: _SkeletonBar(height: r.rh(15), radius: 4)),
                  SizedBox(width: r.rw(8)),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.vendorDarkCard,
                      borderRadius: BorderRadius.circular(r.rw(999)),
                    ),
                    child: SizedBox(width: r.rw(66), height: r.rh(32)),
                  ),
                ],
              ),
            ),
            // Scrollable body area
            Expanded(
              child: Padding(
                padding: r.screenInsets(top: r.rh(16), bottom: r.rh(24)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Metrics 2×2 grid
                    Row(
                      children: [
                        Expanded(child: _MetricTileShell(r: r)),
                        SizedBox(width: r.rw(12)),
                        Expanded(child: _MetricTileShell(r: r)),
                      ],
                    ),
                    SizedBox(height: r.rh(12)),
                    Row(
                      children: [
                        Expanded(child: _MetricTileShell(r: r)),
                        SizedBox(width: r.rw(12)),
                        Expanded(child: _MetricTileShell(r: r)),
                      ],
                    ),
                    SizedBox(height: r.rh(16)),
                    // Quick actions row (3 buttons)
                    Row(
                      children: [
                        Expanded(child: _QuickActionShell(r: r)),
                        SizedBox(width: r.rw(8)),
                        Expanded(child: _QuickActionShell(r: r)),
                        SizedBox(width: r.rw(8)),
                        Expanded(child: _QuickActionShell(r: r)),
                      ],
                    ),
                    SizedBox(height: r.rh(22)),
                    // Recent orders section header + 3 rows
                    _SkeletonBar(height: r.rh(16), width: r.rw(130), radius: 4),
                    SizedBox(height: r.rh(12)),
                    _OrderRowShell(r: r),
                    SizedBox(height: r.rh(10)),
                    _OrderRowShell(r: r),
                    SizedBox(height: r.rh(10)),
                    _OrderRowShell(r: r),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTileShell extends StatelessWidget {
  const _MetricTileShell({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SkeletonBar(height: r.rh(11), width: r.rw(60), radius: 4),
          SizedBox(height: r.rh(8)),
          _SkeletonBar(height: r.rh(22), width: r.rw(80), radius: 4),
        ],
      ),
    );
  }
}

class _QuickActionShell extends StatelessWidget {
  const _QuickActionShell({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Column(
        children: [
          _SkeletonCircle(size: r.rw(28)),
          SizedBox(height: r.rh(6)),
          Center(
            child: _SkeletonBar(height: r.rh(10), width: r.rw(48), radius: 4),
          ),
        ],
      ),
    );
  }
}

class _OrderRowShell extends StatelessWidget {
  const _OrderRowShell({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Row(
        children: [
          _SkeletonCircle(size: r.rw(36)),
          SizedBox(width: r.rw(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBar(height: r.rh(13), width: r.rw(100), radius: 4),
                SizedBox(height: r.rh(6)),
                _SkeletonBar(height: r.rh(10), width: r.rw(72), radius: 4),
              ],
            ),
          ),
          SizedBox(width: r.rw(10)),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(r.rw(999)),
            ),
            child: SizedBox(width: r.rw(56), height: r.rh(24)),
          ),
        ],
      ),
    );
  }
}

// ── Orders tab skeleton ────────────────────────────────────────────────────────

class _OrdersTabSkeleton extends StatelessWidget {
  const _OrdersTabSkeleton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _SkeletonPulse(
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: r.screenInsets(top: r.rh(12), bottom: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBar(height: r.rh(28), width: r.rw(100), radius: 6),
                SizedBox(height: r.rh(18)),
                // Tab bar
                Row(
                  children: [
                    Expanded(
                      child: _SkeletonBar(height: r.rh(36), radius: r.radiusSm),
                    ),
                    SizedBox(width: r.rw(8)),
                    Expanded(
                      child: _SkeletonBar(height: r.rh(36), radius: r.radiusSm),
                    ),
                    SizedBox(width: r.rw(8)),
                    Expanded(
                      child: _SkeletonBar(height: r.rh(36), radius: r.radiusSm),
                    ),
                  ],
                ),
                SizedBox(height: r.rh(16)),
                _OrderRowShell(r: r),
                SizedBox(height: r.rh(10)),
                _OrderRowShell(r: r),
                SizedBox(height: r.rh(10)),
                _OrderRowShell(r: r),
                SizedBox(height: r.rh(10)),
                _OrderRowShell(r: r),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Catalog tab skeleton ───────────────────────────────────────────────────────

class _CatalogTabSkeleton extends StatelessWidget {
  const _CatalogTabSkeleton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _SkeletonPulse(
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: r.screenInsets(top: r.rh(12), bottom: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBar(height: r.rh(28), width: r.rw(110), radius: 6),
                SizedBox(height: r.rh(16)),
                // Filter chips row
                Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(r.rw(999)),
                        ),
                        child: SizedBox(
                          width: r.rw(60 + i * 14.0),
                          height: r.rh(32),
                        ),
                      ),
                      SizedBox(width: r.rw(8)),
                    ],
                  ],
                ),
                SizedBox(height: r.rh(16)),
                Expanded(
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: r.rw(10),
                      mainAxisSpacing: r.rh(10),
                      childAspectRatio: 0.78,
                    ),
                    itemCount: 4,
                    itemBuilder: (_, __) => _CatalogTileShell(r: r),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogTileShell extends StatelessWidget {
  const _CatalogTileShell({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(r.radiusMd),
                  topRight: Radius.circular(r.radiusMd),
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: EdgeInsets.all(r.rw(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonBar(height: r.rh(12), radius: 4),
                  SizedBox(height: r.rh(6)),
                  _SkeletonBar(height: r.rh(10), width: r.rw(60), radius: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Messages tab skeleton ──────────────────────────────────────────────────────

class _MessagesTabSkeleton extends StatelessWidget {
  const _MessagesTabSkeleton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _SkeletonPulse(
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: r.screenInsets(top: r.rh(12), bottom: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBar(height: r.rh(28), width: r.rw(130), radius: 6),
                SizedBox(height: r.rh(16)),
                _ThreadRowShell(r: r),
                SizedBox(height: r.rh(10)),
                _ThreadRowShell(r: r),
                SizedBox(height: r.rh(10)),
                _ThreadRowShell(r: r),
                SizedBox(height: r.rh(10)),
                _ThreadRowShell(r: r),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThreadRowShell extends StatelessWidget {
  const _ThreadRowShell({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Row(
        children: [
          _SkeletonCircle(size: r.rw(42)),
          SizedBox(width: r.rw(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBar(height: r.rh(13), width: r.rw(120), radius: 4),
                SizedBox(height: r.rh(6)),
                _SkeletonBar(height: r.rh(10), radius: 4),
              ],
            ),
          ),
          SizedBox(width: r.rw(12)),
          _SkeletonBar(height: r.rh(10), width: r.rw(32), radius: 4),
        ],
      ),
    );
  }
}
