import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/customer_preview_photos.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/customer_avatar.dart';
import '../../dashboard/domain/vendor_dashboard.dart';
import '../../orders/domain/vendor_order.dart';
import '../../store/domain/store_preview_images.dart';

enum VendorOrderStatus {
  pending,
  preparing,
  delivered,
  notAccepted,
  cancelled,
  rejected,
}

class VendorRecentOrder {
  const VendorRecentOrder({
    this.orderId = '',
    required this.customerName,
    required this.orderNumber,
    required this.itemCount,
    required this.status,
    this.customerPhotoUrl,
    this.fulfillmentType = 'VENDOR_DELIVERY',
  });

  final String orderId;
  final String customerName;
  final String? customerPhotoUrl;
  final String orderNumber;
  final int itemCount;
  final VendorOrderStatus status;
  final String fulfillmentType;

  String get fulfillmentLabel => vendorFulfillmentLabel(fulfillmentType);

  String get customerInitials {
    final parts = customerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'NA';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

class VendorDashboardScreen extends StatelessWidget {
  VendorDashboardScreen({
    super.key,
    String? shopName,
    this.ownerPhotoUrl = StorePreviewImages.ownerProfile,
    this.isOnline = true,
    this.operationalStatus,
    this.pendingRequestCount = 2,
    this.nextExpiryLabel = '03:45 mins',
    this.nextExpiryAt,
    this.todaysSales = '₹12,450',
    this.ordersToday = '18',
    this.catalogViews = '342',
    this.adSpend = '₹150',
    this.recentOrders = const [
      VendorRecentOrder(
        orderId: 'preview-1032',
        customerName: 'Rahul Sharma',
        customerPhotoUrl: CustomerPreviewPhotos.rahul,
        orderNumber: '#1032',
        itemCount: 2,
        status: VendorOrderStatus.pending,
      ),
      VendorRecentOrder(
        orderId: 'preview-1031',
        customerName: 'Priya Nair',
        customerPhotoUrl: CustomerPreviewPhotos.priya,
        orderNumber: '#1031',
        itemCount: 4,
        status: VendorOrderStatus.preparing,
      ),
      VendorRecentOrder(
        orderId: 'preview-1029',
        customerName: 'Aman Verma',
        customerPhotoUrl: CustomerPreviewPhotos.aman,
        orderNumber: '#1029',
        itemCount: 1,
        status: VendorOrderStatus.delivered,
      ),
    ],
    this.onReviewOrders,
    this.onExpiryElapsed,
    this.onSeeAllOrders,
    this.onAddProduct,
    this.onBuyAd,
    this.onTimings,
    this.onOrderTap,
    this.onOnlineToggle,
  }) : shopName = _normalizeShopName(shopName);

  final String shopName;
  final String? ownerPhotoUrl;
  final bool isOnline;
  final String? operationalStatus;
  final int pendingRequestCount;
  final String nextExpiryLabel;
  final DateTime? nextExpiryAt;
  final String todaysSales;
  final String ordersToday;
  final String catalogViews;
  final String adSpend;
  final List<VendorRecentOrder> recentOrders;
  final VoidCallback? onReviewOrders;
  final VoidCallback? onExpiryElapsed;
  final VoidCallback? onSeeAllOrders;
  final VoidCallback? onAddProduct;
  final VoidCallback? onBuyAd;
  final VoidCallback? onTimings;
  final ValueChanged<VendorRecentOrder>? onOrderTap;
  final VoidCallback? onOnlineToggle;

  static String _normalizeShopName(String? value) {
    if (value == null) return 'Sharma General Store';
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'Your shop' : trimmed;
  }

  String get _initials {
    final parts = shopName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'YS';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final displayName = shopName;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          _DashboardHeader(
            initials: _initials,
            shopName: displayName,
            ownerPhotoUrl: ownerPhotoUrl,
            isOnline: isOnline,
            operationalStatus: operationalStatus,
            onOnlineToggle: onOnlineToggle,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: r.screenInsets(top: r.rh(16), bottom: r.rh(24)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (pendingRequestCount > 0)
                    _PendingRequestsBanner(
                      count: pendingRequestCount,
                      nextExpiryLabel: nextExpiryLabel,
                      nextExpiryAt: nextExpiryAt,
                      onReviewOrders: onReviewOrders,
                      onExpiryElapsed: onExpiryElapsed,
                    ),
                  if (pendingRequestCount > 0) VGapPx(16),
                  _MetricsGrid(
                    todaysSales: todaysSales,
                    ordersToday: ordersToday,
                    catalogViews: catalogViews,
                    adSpend: adSpend,
                  ),
                  VGapPx(16),
                  _QuickActionsRow(
                    onAddProduct: onAddProduct,
                    onBuyAd: onBuyAd,
                    onTimings: onTimings,
                  ),
                  VGapPx(22),
                  _RecentOrdersSection(
                    orders: recentOrders,
                    onSeeAll: onSeeAllOrders,
                    onOrderTap: onOrderTap,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.initials,
    required this.shopName,
    required this.isOnline,
    this.operationalStatus,
    this.ownerPhotoUrl,
    this.onOnlineToggle,
  });

  final String initials;
  final String shopName;
  final String? ownerPhotoUrl;
  final bool isOnline;
  final String? operationalStatus;
  final VoidCallback? onOnlineToggle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      color: AppColors.vendorDark,
      padding: r.screenInsets(top: topInset + r.rh(14), bottom: r.rh(18)),
      child: Row(
        children: [
          CustomerAvatar(
            key: const Key('dashboard_owner_avatar'),
            size: r.rw(44),
            initials: initials,
            photoUrl: ownerPhotoUrl,
            backgroundColor: AppColors.vendorDarkCard,
            fontSize: r.sp(14),
          ),
          HGapPx(12),
          Expanded(
            child: Text(
              shopName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          HGapPx(8),
          _OnlineStatusButton(
            isOnline: isOnline,
            operationalStatus: operationalStatus,
            onPressed: onOnlineToggle,
          ),
        ],
      ),
    );
  }
}

class _OnlineStatusButton extends StatelessWidget {
  const _OnlineStatusButton({
    required this.isOnline,
    this.operationalStatus,
    this.onPressed,
  });

  final bool isOnline;
  final String? operationalStatus;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final status = operationalStatus ?? (isOnline ? 'OPEN' : 'CLOSED');
    final label = switch (status) {
      'OPEN' => 'Open',
      'BUSY' => 'Busy',
      _ => 'Closed',
    };
    final accent = switch (status) {
      'OPEN' => AppColors.success,
      'BUSY' => AppColors.warning,
      _ => AppColors.textMuted,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('dashboard_online_toggle'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(r.rw(999)),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: status == 'CLOSED'
                ? Colors.white.withValues(alpha: 0.08)
                : accent.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(r.rw(999)),
            border: Border.all(
              color: status == 'CLOSED'
                  ? Colors.white.withValues(alpha: 0.14)
                  : accent.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: r.rw(7),
                height: r.rw(7),
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingRequestsBanner extends StatefulWidget {
  const _PendingRequestsBanner({
    required this.count,
    required this.nextExpiryLabel,
    this.nextExpiryAt,
    this.onReviewOrders,
    this.onExpiryElapsed,
  });

  final int count;
  final String nextExpiryLabel;
  final DateTime? nextExpiryAt;
  final VoidCallback? onReviewOrders;
  final VoidCallback? onExpiryElapsed;

  @override
  State<_PendingRequestsBanner> createState() => _PendingRequestsBannerState();
}

class _PendingRequestsBannerState extends State<_PendingRequestsBanner> {
  Timer? _timer;
  String _expiryLabel = '--';
  var _notifiedExpiry = false;

  @override
  void initState() {
    super.initState();
    _syncExpiryLabel();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _syncExpiryLabel(),
    );
  }

  @override
  void didUpdateWidget(covariant _PendingRequestsBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nextExpiryAt != widget.nextExpiryAt ||
        oldWidget.nextExpiryLabel != widget.nextExpiryLabel) {
      _notifiedExpiry = false;
      _syncExpiryLabel();
    }
  }

  void _syncExpiryLabel() {
    final label = widget.nextExpiryAt != null
        ? VendorDashboard.formatExpiryLabel(widget.nextExpiryAt)
        : widget.nextExpiryLabel;
    if (label == 'Expired') {
      _notifyExpiry();
    }
    if (!mounted || label == _expiryLabel) return;
    setState(() => _expiryLabel = label);
  }

  void _notifyExpiry() {
    if (_notifiedExpiry) return;
    _notifiedExpiry = true;
    widget.onExpiryElapsed?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final requestLabel = widget.count == 1
        ? '1 Pending Request'
        : '${widget.count} Pending Requests';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16), vertical: r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.brandOrange,
        borderRadius: BorderRadius.circular(r.rw(16)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  requestLabel,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                VGapPx(4),
                Text(
                  'Next expiry in $_expiryLabel',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          HGapPx(10),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(r.rw(999)),
            child: InkWell(
              key: const Key('review_orders_button'),
              onTap: widget.onReviewOrders,
              borderRadius: BorderRadius.circular(r.rw(999)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(14),
                  vertical: r.rh(10),
                ),
                child: Text(
                  'Review Orders',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandOrange,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.todaysSales,
    required this.ordersToday,
    required this.catalogViews,
    required this.adSpend,
  });

  final String todaysSales;
  final String ordersToday;
  final String catalogViews;
  final String adSpend;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(label: "TODAY'S SALES", value: todaysSales),
            ),
            SizedBox(width: r.rw(12)),
            Expanded(
              child: _MetricCard(label: 'ORDERS TODAY', value: ordersToday),
            ),
          ],
        ),
        VGapPx(12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(label: 'PRODUCTS', value: catalogViews),
            ),
            SizedBox(width: r.rw(12)),
            Expanded(
              child: _MetricCard(label: 'AD SPEND', value: adSpend),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({this.onAddProduct, this.onBuyAd, this.onTimings});

  final VoidCallback? onAddProduct;
  final VoidCallback? onBuyAd;
  final VoidCallback? onTimings;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_add_product'),
            label: 'Add Product',
            onTap: onAddProduct,
          ),
        ),
        SizedBox(width: r.rw(8)),
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_buy_ad'),
            label: 'Buy Ad',
            onTap: onBuyAd,
          ),
        ),
        SizedBox(width: r.rw(8)),
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_timings'),
            label: 'Timings',
            onTap: onTimings,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(12)),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: r.rh(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(12)),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentOrdersSection extends StatelessWidget {
  const _RecentOrdersSection({
    required this.orders,
    this.onSeeAll,
    this.onOrderTap,
  });

  final List<VendorRecentOrder> orders;
  final VoidCallback? onSeeAll;
  final ValueChanged<VendorRecentOrder>? onOrderTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'RECENT ORDERS',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            GestureDetector(
              key: const Key('see_all_orders'),
              onTap: onSeeAll,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: r.rh(4)),
                child: Text(
                  'See all',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandOrange,
                  ),
                ),
              ),
            ),
          ],
        ),
        VGapPx(10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(14)),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
          ),
          child: orders.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(16),
                    vertical: r.rh(20),
                  ),
                  child: Text(
                    'No orders yet. New orders will appear here.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < orders.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border.withValues(alpha: 0.8),
                        ),
                      _RecentOrderTile(
                        order: orders[i],
                        onTap: onOrderTap == null
                            ? null
                            : () => onOrderTap!(orders[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  const _RecentOrderTile({required this.order, this.onTap});

  final VendorRecentOrder order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemLabel = order.itemCount == 1
        ? '1 item'
        : '${order.itemCount} items';
    final subtitleStyle = GoogleFonts.inter(
      fontSize: r.sp(12),
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(14)),
        child: Row(
          children: [
            CustomerAvatar(
              size: r.rw(40),
              initials: order.customerInitials,
              photoUrl: order.customerPhotoUrl,
              fontSize: r.sp(12),
            ),
            HGapPx(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(3),
                  Text(
                    order.orderNumber,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: subtitleStyle,
                  ),
                  VGapPx(2),
                  Text(
                    order.fulfillmentLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: subtitleStyle,
                  ),
                  VGapPx(2),
                  Text(itemLabel, style: subtitleStyle),
                ],
              ),
            ),
            HGapPx(10),
            _OrderStatusChip(
              status: order.status,
              isPickup: vendorIsPickup(order.fulfillmentType),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderStatusChip extends StatelessWidget {
  const _OrderStatusChip({required this.status, required this.isPickup});

  final VendorOrderStatus status;
  final bool isPickup;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final (label, fg, bg) = switch (status) {
      VendorOrderStatus.pending => (
        'PENDING',
        AppColors.pending,
        AppColors.pendingBg,
      ),
      VendorOrderStatus.preparing => (
        'PREPARING',
        AppColors.preparing,
        AppColors.preparingBg,
      ),
      VendorOrderStatus.delivered => (
        vendorFulfilledChipLabel(isPickup: isPickup),
        AppColors.delivered,
        AppColors.deliveredBg,
      ),
      VendorOrderStatus.notAccepted => (
        'NOT ACCEPTED',
        AppColors.textSecondary,
        const Color(0xFFF3F4F6),
      ),
      VendorOrderStatus.cancelled => (
        'CANCELLED',
        AppColors.textSecondary,
        const Color(0xFFF3F4F6),
      ),
      VendorOrderStatus.rejected => (
        'REJECTED',
        AppColors.textSecondary,
        const Color(0xFFF3F4F6),
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(6)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(r.rw(8)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: fg,
        ),
      ),
    );
  }
}
