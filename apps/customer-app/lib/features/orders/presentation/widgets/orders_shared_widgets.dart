import 'package:flutter/material.dart';
import '../../../profile/presentation/widgets/profile_widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_url_resolver.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/orders_formatters.dart';
import '../../data/orders_models.dart';

class OrdersHeader extends StatelessWidget {
  const OrdersHeader({super.key, this.onHelp, this.onBack});

  final VoidCallback? onHelp;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(),
      child: Row(
        children: [
          if (onBack != null) ...[
            AppBackButton(onPressed: onBack!),
            SizedBox(width: r.headerBackGap),
          ] else
            // As a tab, line the title up with the cards below.
            SizedBox(width: r.rw(16) - r.headerPadding().left),
          Expanded(
            child: Text(
              'My Orders',
              style: GoogleFonts.figtree(
                fontSize: r.sp(24),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
              ),
            ),
          ),
          _HeaderCircleButton(icon: LucideIcons.circleHelp, onTap: onHelp),
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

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

class OrdersCategoryTabs extends StatelessWidget {
  const OrdersCategoryTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final OrderCategoryFilter selected;
  final ValueChanged<OrderCategoryFilter> onSelected;

  static const _labels = {
    OrderCategoryFilter.all: 'All',
    OrderCategoryFilter.delivery: 'Delivery',
    OrderCategoryFilter.pickup: 'Pickup',
    OrderCategoryFilter.bookings: 'Bookings',
    OrderCategoryFilter.food: 'Food',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      key: const Key('orders-category-tabs'),
      scrollDirection: Axis.horizontal,
      padding: r.screenPadding.copyWith(top: r.rh(16), bottom: r.rh(4)),
      child: Row(
        children: OrderCategoryFilter.values.map((filter) {
          final isSelected = filter == selected;
          return Padding(
            padding: EdgeInsets.only(right: r.rw(8)),
            child: _CategoryTab(
              label: _labels[filter]!,
              selected: isSelected,
              onTap: () => onSelected(filter),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(8),
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.homeNavActive : AppColors.surface,
              borderRadius: BorderRadius.circular(r.rw(999)),
              border: Border.all(
                color: selected
                    ? AppColors.homeNavActive
                    : AppColors.border.withValues(alpha: 0.9),
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.homeNavActive.withValues(alpha: 0.18),
                        blurRadius: r.rw(8),
                        offset: Offset(0, r.rh(2)),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
          VGapPx(6),
          SizedBox(
            height: r.rh(7),
            child: selected
                ? CustomPaint(
                    size: Size(r.rw(12), r.rh(7)),
                    painter: const _TabCaretPainter(),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _TabCaretPainter extends CustomPainter {
  const _TabCaretPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.homeNavActive);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OrdersCardChrome extends StatelessWidget {
  const OrdersCardChrome({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
      ),
      child: child,
    );
  }
}

/// Shop or product picture; the parcel box stands in when there is none.
class OrderThumbnail extends StatelessWidget {
  const OrderThumbnail({
    super.key,
    required this.size,
    this.imageUrl,
    this.imageColor = AppColors.tile,
    this.placeholderIcon = LucideIcons.package,
  });

  final double size;
  final String? imageUrl;
  final Color imageColor;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.r.radiusMd);
    if (ApiUrlResolver.resolve(imageUrl) != null) {
      return HomeCardImage(
        width: size,
        height: size,
        imageColor: imageColor,
        placeholderIcon: placeholderIcon,
        imageUrl: imageUrl,
        borderRadius: radius,
      );
    }
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(color: AppColors.tile, borderRadius: radius),
      child: const Image(
        image: AssetImage('assets/images/home/icons3d/parcel-box.png'),
      ),
    );
  }
}

/// "2 items · Self pickup"; the count is left out when unknown.
String orderDetailLine(int? itemCount, OrderActivityType type) {
  final how = switch (type) {
    OrderActivityType.delivery => 'Home delivery',
    OrderActivityType.pickup => 'Self pickup',
    OrderActivityType.booking => 'Service booking',
  };
  if (itemCount == null || itemCount <= 0) return how;
  return '$itemCount ${itemCount == 1 ? 'item' : 'items'} · $how';
}

class OrderStoreHeader extends StatelessWidget {
  const OrderStoreHeader({
    super.key,
    required this.storeName,
    required this.detail,
    required this.totalAmount,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
    this.savedAmount,
    this.dateLabel,
    this.onTap,
  });

  final String storeName;

  /// Line under the shop name, e.g. "2 items · Self pickup".
  final String detail;
  final int totalAmount;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final int? savedAmount;
  final String? dateLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final logoSize = r.rw(68);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderThumbnail(
            size: logoSize,
            imageUrl: imageUrl,
            imageColor: imageColor,
            placeholderIcon: placeholderIcon,
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        storeName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    HGapPx(8),
                    Text(
                      OrdersFormatters.inr(totalAmount),
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavy,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: r.rh(2)),
                      child: Icon(
                        LucideIcons.chevronRight,
                        size: r.sp(16),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                VGapPx(4),
                Text(
                  detail,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (savedAmount != null) ...[
                  VGapPx(3),
                  OrderSavingsRow(amount: savedAmount!),
                ],
                if (dateLabel != null) ...[
                  VGapPx(3),
                  Text(
                    dateLabel!,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OrderSavingsRow extends StatelessWidget {
  const OrderSavingsRow({super.key, required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Flexible(
          child: Text(
            'Saved with offer',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
        HGapPx(6),
        Text(
          OrdersFormatters.inr(amount),
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w700,
            color: AppColors.promoGreen,
          ),
        ),
        HGapPx(4),
        Icon(
          Icons.monetization_on_rounded,
          size: r.sp(14),
          color: const Color(0xFFF59E0B),
        ),
      ],
    );
  }
}

class OrderLineItemsBox extends StatelessWidget {
  const OrderLineItemsBox({super.key, required this.items});

  final List<OrderLineItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final r = context.r;
    final preview = items.first;
    final extraCount = items.length - 1;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(10)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (preview.isVeg != null)
            Padding(
              padding: EdgeInsets.only(top: r.rh(2), right: r.rw(8)),
              child: _VegMark(isVeg: preview.isVeg!),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${preview.quantity} X ${preview.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (preview.note != null) ...[
                  VGapPx(2),
                  Text(
                    preview.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (extraCount > 0) ...[
                  VGapPx(2),
                  Text(
                    '+$extraCount more',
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
        ],
      ),
    );
  }
}

class _VegMark extends StatelessWidget {
  const _VegMark({required this.isVeg});

  final bool isVeg;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = isVeg ? AppColors.success : AppColors.error;

    return Container(
      width: r.rw(12),
      height: r.rw(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(r.rw(3)),
      ),
    );
  }
}

class OrderFulfillmentStatusRow extends StatelessWidget {
  const OrderFulfillmentStatusRow({
    super.key,
    required this.activityType,
    required this.statusMessage,
    this.isPositive = true,
  });

  final OrderActivityType activityType;
  final String statusMessage;
  final bool isPositive;

  IconData get _icon => switch (activityType) {
    OrderActivityType.delivery => LucideIcons.bike,
    OrderActivityType.pickup => LucideIcons.store,
    OrderActivityType.booking => LucideIcons.calendarCheck,
  };

  String get _label => switch (activityType) {
    OrderActivityType.delivery => 'home delivery',
    OrderActivityType.pickup => 'self pickup',
    OrderActivityType.booking => 'service booking',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final statusColor = isPositive ? AppColors.success : AppColors.error;

    return Row(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(5),
          ),
          decoration: BoxDecoration(
            color: AppColors.searchChipBg,
            borderRadius: BorderRadius.circular(r.rw(999)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_icon, size: r.sp(12), color: AppColors.searchChipText),
              HGapPx(6),
              Text(
                _label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.searchChipText,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Icon(
          isPositive ? LucideIcons.circleCheck : LucideIcons.circleX,
          size: r.sp(14),
          color: statusColor,
        ),
        HGapPx(6),
        Flexible(
          child: Text(
            statusMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class OrderCardActions extends StatelessWidget {
  const OrderCardActions({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.onLeft,
    required this.onRight,
  });

  final String leftLabel;
  final String rightLabel;
  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OrderGhostButton(label: leftLabel, onTap: onLeft),
        ),
        HGapPx(10),
        Expanded(
          child: OrderGhostButton(
            label: rightLabel,
            onTap: onRight,
            emphasized: true,
          ),
        ),
      ],
    );
  }
}

class OrderCenteredAction extends StatelessWidget {
  const OrderCenteredAction({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('order-centered-action'),
      children: [
        const Spacer(),
        Expanded(
          flex: 2,
          child: OrderGhostButton(label: label, onTap: onTap, emphasized: true),
        ),
        const Spacer(),
      ],
    );
  }
}

class OrderGhostButton extends StatelessWidget {
  const OrderGhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.emphasized = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final foreground = emphasized
        ? AppColors.homeNavActive
        : AppColors.textSecondary;
    final background = emphasized
        ? AppColors.homeNavActive.withValues(alpha: 0.08)
        : AppColors.homeBg;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: r.rh(11)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(
              color: emphasized
                  ? AppColors.homeNavActive.withValues(alpha: 0.18)
                  : AppColors.border.withValues(alpha: 0.9),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class OrdersPromoBanner extends StatelessWidget {
  const OrdersPromoBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.onClose,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(bottom: r.rh(12)),
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(12), r.rw(10), r.rh(12)),
      decoration: BoxDecoration(
        color: AppColors.promoProBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.promoPro.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
                color: AppColors.homeNavy,
              ),
            ),
          ),
          HGapPx(8),
          Material(
            color: AppColors.homeNavActive,
            borderRadius: BorderRadius.circular(r.rw(12)),
            child: InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(r.rw(12)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(16),
                  vertical: r.rh(8),
                ),
                child: Text(
                  actionLabel,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          HGapPx(4),
          GestureDetector(
            onTap: onClose,
            child: Padding(
              padding: EdgeInsets.all(r.rw(4)),
              child: Icon(
                LucideIcons.circleX,
                size: r.sp(16),
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrdersEmptyState extends StatelessWidget {
  const OrdersEmptyState({
    super.key,
    required this.message,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return ProfileEmptyState(
      icon: LucideIcons.package,
      title: message,
      subtitle: subtitle,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
