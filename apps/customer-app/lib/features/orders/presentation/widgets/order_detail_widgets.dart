import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../application/orders_provider.dart';
import '../../data/orders_formatters.dart';
import '../../data/orders_models.dart';
import 'active_orders_widgets.dart';
import 'orders_shared_widgets.dart';

class OrderDetailHeader extends StatelessWidget {
  const OrderDetailHeader({
    super.key,
    required this.order,
    required this.onBack,
    required this.onChat,
  });

  final OrderDetail order;
  final VoidCallback onBack;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(bottom: 8),
      child: Row(
        children: [
          _CircleIconButton(icon: CupertinoIcons.back, onTap: onBack),
          SizedBox(width: r.headerBackGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your order',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeNavy,
                  ),
                ),
                VGapPx(2),
                Text(
                  order.locationLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          HGapPx(8),
          _CircleIconButton(icon: LucideIcons.messageCircle, onTap: onChat),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Icon(icon, size: r.iconSm, color: AppColors.homeNavActive),
        ),
      ),
    );
  }
}

class OrderStatusCard extends StatelessWidget {
  const OrderStatusCard({super.key, required this.order});

  final OrderDetail order;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final statusColor = order.isCancelled
        ? AppColors.error
        : order.isComplete
        ? AppColors.success
        : AppColors.homeNavActive;
    final savings = _savingsText(order);

    return OrdersCardChrome(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: r.rw(48),
                height: r.rw(48),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  order.isCancelled
                      ? LucideIcons.circleX
                      : order.isComplete
                      ? LucideIcons.check
                      : LucideIcons.package,
                  size: r.sp(22),
                  color: statusColor,
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.statusTitle,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(20),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavy,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Order Id: ${order.orderNumber}',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (order.isActive && order.currentStage != null) ...[
            VGapPx(16),
            OrderProgressTracker(
              currentStage: order.currentStage!,
              activityType: order.activityType,
              needsPreparation: order.isFood,
            ),
          ],
          if (savings.isNotEmpty) ...[
            VGapPx(14),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(12),
                vertical: r.rh(10),
              ),
              decoration: BoxDecoration(
                color: AppColors.promoProBg,
                borderRadius: BorderRadius.circular(r.rw(12)),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.badgePercent,
                    size: r.sp(16),
                    color: AppColors.promoPro,
                  ),
                  HGapPx(8),
                  Expanded(
                    child: Text(
                      savings,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w700,
                        color: AppColors.promoPro,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _savingsText(OrderDetail order) {
    final saved = order.savedAmount;
    if (saved == null || saved <= 0) {
      return '';
    }
    final savedText = 'Saved ${OrdersFormatters.inr(saved)}';
    if (order.bill.deliveryFee == 0 &&
        order.fulfillmentType != OrderFulfillmentType.selfPickup &&
        order.activityType != OrderActivityType.booking) {
      return '$savedText + Free Delivery';
    }
    if (order.couponLabel != null) {
      return '$savedText with ${order.couponLabel}';
    }
    return '$savedText with offer';
  }
}

class OrderRateCard extends ConsumerStatefulWidget {
  const OrderRateCard({
    super.key,
    required this.order,
    required this.expanded,
    required this.onToggle,
  });

  final OrderDetail order;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  ConsumerState<OrderRateCard> createState() => _OrderRateCardState();
}

class _OrderRateCardState extends ConsumerState<OrderRateCard> {
  late final TextEditingController _commentController;
  int? _draftRating;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  bool _isSubmitted(OrderReview? submitted) {
    return submitted != null || widget.order.rating != null;
  }

  int? _shownRating(OrderReview? submitted) {
    return submitted?.rating ?? widget.order.rating ?? _draftRating;
  }

  void _selectRating(int rating) {
    final submitted = ref.read(ordersProvider).reviewFor(widget.order.id);
    if (_isSubmitted(submitted)) {
      return;
    }
    setState(() => _draftRating = rating);
  }

  void _submit() {
    final rating = _draftRating;
    if (rating == null) {
      return;
    }
    FocusScope.of(context).unfocus();
    ref
        .read(ordersProvider.notifier)
        .submitReview(
          widget.order.id,
          rating: rating,
          comment: _commentController.text,
        );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Thank you for your review'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.order.canRate) {
      return const SizedBox.shrink();
    }

    final submittedReview = ref.watch(
      ordersProvider.select((state) => state.reviewFor(widget.order.id)),
    );
    final submitted = _isSubmitted(submittedReview);
    final shownRating = _shownRating(submittedReview);
    final r = context.r;
    final showForm = widget.expanded && !submitted && _draftRating != null;

    return OrdersCardChrome(
      child: Column(
        children: [
          GestureDetector(
            onTap: widget.onToggle,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Rate ${widget.order.shopName}',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.homeNavy,
                    ),
                  ),
                ),
                Icon(
                  widget.expanded
                      ? LucideIcons.chevronUp
                      : LucideIcons.chevronDown,
                  size: r.sp(18),
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
          if (widget.expanded) ...[
            VGapPx(14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final star = index + 1;
                final filled = shownRating != null && star <= shownRating;
                return GestureDetector(
                  key: Key('order-rate-star-$star'),
                  onTap: () => _selectRating(star),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                    child: Icon(
                      filled ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: r.sp(32),
                      color: filled
                          ? const Color(0xFFF59E0B)
                          : AppColors.border,
                    ),
                  ),
                );
              }),
            ),
            VGapPx(8),
            Text(
              submitted
                  ? 'Thanks for rating'
                  : _draftRating == null
                  ? 'Tap to rate this order'
                  : 'Add a comment if you like, then submit',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            if (showForm) ...[
              VGapPx(14),
              TextField(
                key: const Key('order-rate-comment'),
                controller: _commentController,
                maxLines: 3,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'How was your order? (optional)',
                  hintStyle: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                  filled: true,
                  fillColor: AppColors.homeBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.radiusMd),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.radiusMd),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.radiusMd),
                    borderSide: const BorderSide(
                      color: AppColors.homeNavActive,
                    ),
                  ),
                  contentPadding: EdgeInsets.all(r.rw(12)),
                ),
              ),
              VGapPx(12),
              SizedBox(
                width: double.infinity,
                height: r.rh(44),
                child: FilledButton(
                  key: const Key('order-rate-submit'),
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.homeNavActive,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.radiusMd),
                    ),
                  ),
                  child: Text(
                    'Submit review',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class OrderDriverCard extends StatelessWidget {
  const OrderDriverCard({super.key, required this.driver});

  final OrderDriver driver;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(48);

    return OrdersCardChrome(
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(avatarSize / 2),
            child: driver.photoUrl != null
                ? cachedRemoteImage(
                    context: context,
                    url: driver.photoUrl!,
                    width: avatarSize,
                    height: avatarSize,
                    error: _fallback(r, avatarSize),
                  )
                : _fallback(r, avatarSize),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driver.name,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(2),
                Text(
                  driver.serviceName ?? driver.vehicleInfo,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                if (driver.completedDeliveries != null) ...[
                  VGapPx(2),
                  Text(
                    '${driver.completedDeliveries} orders delivered',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (driver.rating != null)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(8),
                vertical: r.rh(4),
              ),
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: r.sp(14),
                    color: AppColors.success,
                  ),
                  HGapPx(4),
                  Text(
                    driver.rating!.toStringAsFixed(1),
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w800,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _fallback(AppResponsive r, double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.border,
      child: Icon(LucideIcons.user, size: r.sp(18), color: AppColors.textMuted),
    );
  }
}

class OrderDetailsSection extends StatelessWidget {
  const OrderDetailsSection({
    super.key,
    required this.order,
    required this.expanded,
    required this.onToggle,
    required this.onCallShop,
    required this.onCopyShopId,
    required this.onReorder,
  });

  final OrderDetail order;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onCallShop;
  final VoidCallback onCopyShopId;
  final VoidCallback onReorder;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final original = order.bill.originalTotal;
    final total = order.bill.totalAmount;

    return OrdersCardChrome(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onToggle,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Order Details',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.homeNavy,
                    ),
                  ),
                ),
                Icon(
                  expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: r.sp(18),
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
          VGapPx(8),
          Wrap(
            children: [
              Text(
                'Total Items: ${order.itemCount}  ·  Bill Amount: ',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              if (original > total)
                Text(
                  '${OrdersFormatters.inr(original)} ',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              Text(
                OrdersFormatters.inr(total),
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w800,
                  color: AppColors.homeNavy,
                ),
              ),
            ],
          ),
          if (expanded) ...[
            VGapPx(14),
            _ShopIdentityCard(
              order: order,
              onCallShop: onCallShop,
              onCopyShopId: onCopyShopId,
            ),
            VGapPx(12),
            ...order.items.map(
              (item) => _OrderItemRow(item: item, showVeg: order.isFood),
            ),
            VGapPx(8),
            Divider(color: AppColors.border.withValues(alpha: 0.85)),
            VGapPx(8),
            _BillRow(label: 'Item total', value: order.bill.subtotal),
            if (order.bill.taxAmount > 0)
              _BillRow(label: 'Tax', value: order.bill.taxAmount),
            _BillRow(
              label: 'Delivery fee',
              value: order.bill.deliveryFee,
              valueLabel: order.bill.deliveryFee == 0 ? 'Free' : null,
            ),
            if (order.bill.platformFee > 0)
              _BillRow(label: 'Platform fee', value: order.bill.platformFee),
            if (order.bill.discountAmount > 0)
              _BillRow(
                label: order.couponLabel == null
                    ? 'Discount'
                    : 'Discount (${order.couponLabel})',
                value: -order.bill.discountAmount,
                valueColor: AppColors.promoGreen,
              ),
            VGapPx(6),
            _BillRow(
              label: 'Total',
              value: order.bill.totalAmount,
              emphasized: true,
            ),
            VGapPx(12),
            _MetaChip(icon: LucideIcons.bike, label: order.fulfillmentLabel),
            VGapPx(8),
            _MetaChip(
              icon: LucideIcons.wallet,
              label: '${order.paymentLabel} · ${order.paymentStatusLabel}',
            ),
            VGapPx(6),
            _MetaChip(
              icon: LucideIcons.calendar,
              label: OrdersFormatters.ordinalDate(order.placedAt),
            ),
            if (order.customerNotes != null) ...[
              VGapPx(8),
              Text(
                'Note: ${order.customerNotes}',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            VGapPx(14),
            SizedBox(
              width: double.infinity,
              child: OrderGhostButton(
                label: order.againLabel,
                onTap: onReorder,
                emphasized: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopIdentityCard extends StatelessWidget {
  const _ShopIdentityCard({
    required this.order,
    required this.onCallShop,
    required this.onCopyShopId,
  });

  final OrderDetail order;
  final VoidCallback onCallShop;
  final VoidCallback onCopyShopId;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final logoSize = r.rw(44);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          HomeCardImage(
            width: logoSize,
            height: logoSize,
            imageColor: order.imageColor,
            placeholderIcon: order.placeholderIcon,
            imageUrl: order.imageUrl,
            borderRadius: BorderRadius.circular(r.rw(10)),
          ),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        order.shopName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (order.isVerified) ...[
                      HGapPx(6),
                      Icon(
                        LucideIcons.badgeCheck,
                        size: r.sp(14),
                        color: AppColors.homeNavActive,
                      ),
                    ],
                  ],
                ),
                VGapPx(2),
                Text(
                  order.locality,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(4),
                GestureDetector(
                  onTap: onCopyShopId,
                  child: Text(
                    'Gloxal ID: ${order.nazdikwalaId}',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeNavActive,
                    ),
                  ),
                ),
              ],
            ),
          ),
          HGapPx(8),
          _CircleIconButton(icon: LucideIcons.phone, onTap: onCallShop),
        ],
      ),
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  const _OrderItemRow({required this.item, required this.showVeg});

  final OrderLineItem item;

  /// The veg / non-veg mark only means something on food.
  final bool showVeg;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final total = item.displayTotal;
    final mrpTotal = item.mrp == null ? null : item.mrp! * item.quantity;

    return Padding(
      padding: EdgeInsets.only(bottom: r.rh(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderThumbnail(size: r.rw(64), imageUrl: item.imageUrl),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(6),
                Row(
                  children: [
                    if (showVeg && item.isVeg != null) ...[
                      Container(
                        width: r.rw(10),
                        height: r.rw(10),
                        decoration: BoxDecoration(
                          color: item.isVeg!
                              ? AppColors.success
                              : AppColors.error,
                          borderRadius: BorderRadius.circular(r.rw(2)),
                        ),
                      ),
                      HGapPx(8),
                    ],
                    Text(
                      'Qty ${item.quantity}',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (item.note != null) ...[
                  VGapPx(4),
                  Text(
                    item.note!,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          HGapPx(8),
          if (total != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (mrpTotal != null && mrpTotal > total)
                  Text(
                    OrdersFormatters.inr(mrpTotal),
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                Text(
                  OrdersFormatters.inr(total),
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    this.valueLabel,
    this.valueColor,
    this.emphasized = false,
  });

  final String label;
  final int value;
  final String? valueLabel;
  final Color? valueColor;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color =
        valueColor ??
        (emphasized ? AppColors.homeNavy : AppColors.textSecondary);

    return Padding(
      padding: EdgeInsets.only(bottom: r.rh(6)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.figtree(
                fontSize: r.sp(emphasized ? 14 : 12),
                fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
                color: emphasized
                    ? AppColors.homeNavy
                    : AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            valueLabel ??
                '${value < 0 ? '-' : ''}${OrdersFormatters.inr(value.abs())}',
            style: GoogleFonts.figtree(
              fontSize: r.sp(emphasized ? 14 : 12),
              fontWeight: emphasized ? FontWeight.w800 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rh(8)),
      decoration: BoxDecoration(
        color: AppColors.searchChipBg,
        borderRadius: BorderRadius.circular(r.rw(12)),
      ),
      child: Row(
        children: [
          Icon(icon, size: r.sp(14), color: AppColors.searchChipText),
          HGapPx(8),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.searchChipText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
