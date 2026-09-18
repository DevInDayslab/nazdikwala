import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/customer_avatar.dart';
import '../domain/vendor_order.dart';

enum OrdersTab { pending, active, completed }

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    this.pendingOrders = VendorOrderPreviewData.pending,
    this.activeOrders = VendorOrderPreviewData.active,
    this.completedOrders = VendorOrderPreviewData.completed,
    this.initialTab = OrdersTab.pending,
    this.onOrderTap,
    this.onAcceptOrder,
    this.onAcceptWindowElapsed,
  });

  final List<VendorOrder> pendingOrders;
  final List<VendorOrder> activeOrders;
  final List<VendorOrder> completedOrders;
  final OrdersTab initialTab;
  final ValueChanged<VendorOrder>? onOrderTap;
  final ValueChanged<VendorOrder>? onAcceptOrder;
  final VoidCallback? onAcceptWindowElapsed;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const _pageDuration = Duration(milliseconds: 280);
  static const _pageCurve = Curves.easeOutCubic;

  late final PageController _pageController;
  late OrdersTab _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _pageController = PageController(initialPage: widget.initialTab.index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<VendorOrder> _ordersFor(OrdersTab tab) => switch (tab) {
    OrdersTab.pending => widget.pendingOrders,
    OrdersTab.active => widget.activeOrders,
    OrdersTab.completed => widget.completedOrders,
  };

  void _selectTab(OrdersTab tab) {
    if (_tab == tab) return;
    _pageController.animateToPage(
      tab.index,
      duration: _pageDuration,
      curve: _pageCurve,
    );
  }

  void _onPageChanged(int index) {
    final tab = OrdersTab.values[index];
    if (tab == _tab) return;
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: r.screenInsets(top: r.rh(12), bottom: 0),
              child: Text(
                'Orders',
                style: GoogleFonts.inter(
                  fontSize: r.sp(28),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1.15,
                ),
              ),
            ),
            VGapPx(18),
            Padding(
              padding: r.screenPadding,
              child: _OrdersTabBar(selected: _tab, onChanged: _selectTab),
            ),
            VGapPx(18),
            Expanded(
              child: PageView(
                key: const Key('orders_page_view'),
                controller: _pageController,
                onPageChanged: _onPageChanged,
                children: [
                  for (final tab in OrdersTab.values)
                    _OrdersPage(
                      tab: tab,
                      orders: _ordersFor(tab),
                      onOrderTap: widget.onOrderTap,
                      onAcceptOrder: widget.onAcceptOrder,
                      onAcceptWindowElapsed: widget.onAcceptWindowElapsed,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersPage extends StatelessWidget {
  const _OrdersPage({
    required this.tab,
    required this.orders,
    this.onOrderTap,
    this.onAcceptOrder,
    this.onAcceptWindowElapsed,
  });

  final OrdersTab tab;
  final List<VendorOrder> orders;
  final ValueChanged<VendorOrder>? onOrderTap;
  final ValueChanged<VendorOrder>? onAcceptOrder;
  final VoidCallback? onAcceptWindowElapsed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    if (orders.isEmpty) return _EmptyOrders(tab: tab);

    return ListView.separated(
      key: PageStorageKey(tab),
      padding: r.screenInsets(bottom: r.rh(24)),
      itemCount: orders.length,
      separatorBuilder: (_, _) => VGapPx(14),
      itemBuilder: (context, index) {
        final order = orders[index];
        return _OrderCard(
          order: order,
          onTap: onOrderTap == null ? null : () => onOrderTap!(order),
          onAccept: order.isPending ? () => onAcceptOrder?.call(order) : null,
          onAcceptWindowElapsed: onAcceptWindowElapsed,
        );
      },
    );
  }
}

class _OrdersTabBar extends StatelessWidget {
  const _OrdersTabBar({required this.selected, required this.onChanged});

  final OrdersTab selected;
  final ValueChanged<OrdersTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _OrdersTab(
            label: 'Pending',
            alignment: Alignment.centerLeft,
            isSelected: selected == OrdersTab.pending,
            onTap: () => onChanged(OrdersTab.pending),
          ),
        ),
        Expanded(
          child: _OrdersTab(
            label: 'Active',
            alignment: Alignment.center,
            isSelected: selected == OrdersTab.active,
            onTap: () => onChanged(OrdersTab.active),
          ),
        ),
        Expanded(
          child: _OrdersTab(
            label: 'Completed',
            alignment: Alignment.centerRight,
            isSelected: selected == OrdersTab.completed,
            onTap: () => onChanged(OrdersTab.completed),
          ),
        ),
      ],
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab({
    required this.label,
    required this.alignment,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final Alignment alignment;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Align(
        alignment: alignment,
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                  height: 1.2,
                ),
              ),
              VGapPx(8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: r.rh(3),
                width: isSelected ? r.rw(28) : 0,
                decoration: BoxDecoration(
                  color: AppColors.brandOrange,
                  borderRadius: BorderRadius.circular(r.rw(2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    this.onTap,
    this.onAccept,
    this.onAcceptWindowElapsed,
  });

  final VendorOrder order;
  final VoidCallback? onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onAcceptWindowElapsed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final style = _statusStyle(order);
    final showPendingActions = order.isPending;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(10),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(r.rw(16)),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: r.rw(4), color: style.accent),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        r.rw(14),
                        r.rh(14),
                        r.rw(14),
                        r.rh(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CustomerAvatar(
                                size: r.rw(42),
                                initials: _initialsFor(order.customerName),
                                photoUrl: order.customerPhotoUrl,
                                fontSize: r.sp(13),
                              ),
                              HGapPx(12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      order.titleLabel,
                                      style: GoogleFonts.inter(
                                        fontSize: r.sp(15),
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                        height: 1.25,
                                      ),
                                    ),
                                    VGapPx(4),
                                    Text(
                                      order.fulfillmentMetaLabel,
                                      style: GoogleFonts.inter(
                                        fontSize: r.sp(13),
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              HGapPx(10),
                              _StatusBadge(style: style),
                            ],
                          ),
                          if (order.needsPaymentConfirmation) ...[
                            VGapPx(12),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.rw(10),
                                vertical: r.rh(6),
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningBg,
                                borderRadius: BorderRadius.circular(r.rw(8)),
                              ),
                              child: Text(
                                'Confirm UPI payment',
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(12),
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                          if (!order.isCompleted && order.hasItemSummaries) ...[
                            VGapPx(12),
                            for (
                              var i = 0;
                              i < order.itemSummaries.length;
                              i++
                            ) ...[
                              if (i > 0) VGapPx(4),
                              Text(
                                order.itemSummaries[i],
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(13),
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ],
                          VGapPx(
                            !order.isCompleted && order.hasItemSummaries
                                ? 8
                                : 12,
                          ),
                          if (order.isCompleted)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                order.totalLabel,
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(15),
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    order.itemCountLabel,
                                    style: GoogleFonts.inter(
                                      fontSize: r.sp(13),
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                Text(
                                  order.totalLabel,
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(15),
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          if (showPendingActions) ...[
                            VGapPx(14),
                            _PendingOrderActions(
                              acceptWindow:
                                  order.acceptWindow ?? acceptWindowFallback,
                              expiresAt: order.expiresAt,
                              onAccept: onAccept,
                              onExpired: onAcceptWindowElapsed,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingOrderActions extends StatefulWidget {
  const _PendingOrderActions({
    required this.acceptWindow,
    this.expiresAt,
    this.onAccept,
    this.onExpired,
  });

  final Duration acceptWindow;
  final DateTime? expiresAt;
  final VoidCallback? onAccept;
  final VoidCallback? onExpired;

  @override
  State<_PendingOrderActions> createState() => _PendingOrderActionsState();
}

class _PendingOrderActionsState extends State<_PendingOrderActions> {
  late Duration _remaining;
  DateTime? _deadline;
  Timer? _timer;
  var _notifiedExpired = false;

  @override
  void initState() {
    super.initState();
    _deadline = widget.expiresAt;
    _remaining = _deadline != null
        ? remainingAcceptWindow(_deadline)
        : widget.acceptWindow;
    if (_remaining.inSeconds <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _notifyExpired());
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final next = _deadline != null
          ? remainingAcceptWindow(_deadline)
          : _remaining - const Duration(seconds: 1);
      if (next.inSeconds <= 0) {
        _timer?.cancel();
        setState(() => _remaining = Duration.zero);
        _notifyExpired();
        return;
      }
      setState(() => _remaining = next);
    });
  }

  void _notifyExpired() {
    if (_notifiedExpired) return;
    _notifiedExpired = true;
    widget.onExpired?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerLabel {
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final expired = _remaining.inSeconds <= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: r.rh(44),
          child: ElevatedButton(
            key: const Key('pending_order_accept_button'),
            onPressed: expired ? null : widget.onAccept,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.brandOrange.withValues(
                alpha: 0.45,
              ),
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.rw(12)),
              ),
            ),
            child: Text(
              'Accept Order',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        VGapPx(10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              key: const Key('pending_order_timer'),
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(12),
                vertical: r.rh(6),
              ),
              decoration: BoxDecoration(
                color: expired ? AppColors.errorBg : AppColors.pendingBg,
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              child: Text(
                expired ? 'Expired' : 'Expires in $_timerLabel',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: expired ? AppColors.error : AppColors.brandOrange,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusStyle {
  const _StatusStyle({
    required this.label,
    required this.accent,
    required this.background,
  });

  final String label;
  final Color accent;
  final Color background;
}

_StatusStyle _statusStyle(VendorOrder order) {
  return switch (order.status) {
    VendorListOrderStatus.pending => const _StatusStyle(
      label: 'PENDING',
      accent: AppColors.pending,
      background: AppColors.pendingBg,
    ),
    VendorListOrderStatus.preparing => const _StatusStyle(
      label: 'PREPARING',
      accent: AppColors.vendorDark,
      background: Color(0xFFEEF1F7),
    ),
    VendorListOrderStatus.outForDelivery => const _StatusStyle(
      label: 'OUT FOR DELIVERY',
      accent: AppColors.delivered,
      background: AppColors.deliveredBg,
    ),
    VendorListOrderStatus.delivered => _StatusStyle(
      label: vendorFulfilledChipLabel(isPickup: order.isPickup),
      accent: AppColors.delivered,
      background: AppColors.deliveredBg,
    ),
    VendorListOrderStatus.notAccepted => const _StatusStyle(
      label: 'NOT ACCEPTED',
      accent: AppColors.textSecondary,
      background: Color(0xFFF3F4F6),
    ),
    VendorListOrderStatus.cancelled => const _StatusStyle(
      label: 'CANCELLED',
      accent: AppColors.textSecondary,
      background: Color(0xFFF3F4F6),
    ),
    VendorListOrderStatus.rejected => const _StatusStyle(
      label: 'REJECTED',
      accent: AppColors.textSecondary,
      background: Color(0xFFF3F4F6),
    ),
  };
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.style});

  final _StatusStyle style;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(6)),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(r.rw(8)),
      ),
      child: Text(
        style.label,
        style: GoogleFonts.inter(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: style.accent,
        ),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders({required this.tab});

  final OrdersTab tab;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final label = switch (tab) {
      OrdersTab.pending => 'No pending orders',
      OrdersTab.active => 'No active orders',
      OrdersTab.completed => 'No completed orders',
    };

    return Center(
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(14),
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

String _initialsFor(String name) {
  final parts = name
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
