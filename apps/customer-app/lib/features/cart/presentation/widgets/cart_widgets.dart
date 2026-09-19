import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../shops/data/shops_mock_data.dart';
import '../../../shops/data/shops_models.dart';
import '../../../shops/presentation/shop_navigation.dart';
import '../../application/checkout_delivery_provider.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';
import '../../data/checkout_delivery_models.dart';

const _cartAccent = AppColors.promoGreen;

enum CartCategoryFilter { all, delivery, pickup }

class CartHeader extends StatelessWidget {
  const CartHeader({super.key, required this.itemCount});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'My Cart',
              style: GoogleFonts.inter(
                fontSize: r.sp(24),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
              ),
            ),
          ),
          _HeaderCountBadge(count: itemCount),
        ],
      ),
    );
  }
}

class _HeaderCountBadge extends StatelessWidget {
  const _HeaderCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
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
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w800,
          color: AppColors.homeNavActive,
        ),
      ),
    );
  }
}

class CartCategoryTabs extends StatelessWidget {
  const CartCategoryTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final CartCategoryFilter selected;
  final ValueChanged<CartCategoryFilter> onSelected;

  static const _labels = {
    CartCategoryFilter.all: 'All',
    CartCategoryFilter.delivery: 'Delivery',
    CartCategoryFilter.pickup: 'Pickup',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      key: const Key('cart-category-tabs'),
      scrollDirection: Axis.horizontal,
      padding: r.screenPadding.copyWith(top: r.rh(16), bottom: r.rh(4)),
      child: Row(
        children: CartCategoryFilter.values.map((filter) {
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
              style: GoogleFonts.inter(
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

class CartSectionLabel extends StatelessWidget {
  const CartSectionLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: r.rh(10)),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class CartCardChrome extends StatelessWidget {
  const CartCardChrome({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: child,
    );
  }
}

class CartSellerSection extends ConsumerWidget {
  const CartSellerSection({
    super.key,
    required this.group,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onCheckout,
    required this.addressLabel,
    required this.addressLine,
  });

  final CartSellerGroup group;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final ValueChanged<String> onRemove;
  final VoidCallback onCheckout;
  final String addressLabel;
  final String addressLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final shop = ShopsMockData.shopById(group.sellerId);
    final fulfillmentAsync =
        ref.watch(checkoutVendorFulfillmentProvider(group.sellerId));
    return fulfillmentAsync.when(
      skipLoadingOnReload: true,
      loading: () => CartCardChrome(
        child: SizedBox(
          height: r.rh(120),
          child: SkeletonPulse(
            child: Padding(
              padding: EdgeInsets.all(r.rw(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBar(height: r.rh(14), width: r.rw(160), radius: 4),
                  SizedBox(height: r.rh(10)),
                  SkeletonBar(height: r.rh(12), radius: 4),
                  SizedBox(height: r.rh(10)),
                  SkeletonBar(height: r.rh(12), width: r.rw(120), radius: 4),
                ],
              ),
            ),
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (vendorFulfillment) => _buildContent(
        context,
        ref,
        r,
        shop,
        vendorFulfillment,
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppResponsive r,
    ShopItem? shop,
    VendorCheckoutFulfillment vendorFulfillment,
  ) {
    final deliveryConfig = checkoutDeliveryConfigFor(
      group,
      vendorFulfillment: vendorFulfillment,
    );
    final deliverySelection = watchCheckoutDeliverySelection(
      ref,
      group.sellerId,
    );
    final deliveryNotifier = checkoutDeliveryNotifier(ref, group.sellerId);
    final resolvedSelection = resolvedDeliverySelectionFor(
      group,
      deliverySelection,
      vendorFulfillment: vendorFulfillment,
    );
    final deliveryFee = checkoutDeliveryFee(
      group: group,
      selection: resolvedSelection,
      vendorFulfillment: vendorFulfillment,
    );
    final sellerTotal = checkoutTotalPayable(
      group: group,
      selection: resolvedSelection,
      vendorFulfillment: vendorFulfillment,
    );
    final isDelivery = resolvedSelection.isDelivery;
    final locality = shop?.locality ?? shop?.distance ?? group.sellerName;

    return CartCardChrome(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CartStoreHeader(
            sellerName: group.sellerName,
            locality: locality,
            totalAmount: sellerTotal,
            imageColor:
                shop?.imageColor ??
                AppColors.homeNavActive.withValues(alpha: 0.15),
            placeholderIcon: shop?.placeholderIcon ?? LucideIcons.store,
            imageUrl: shop?.imageUrl,
            savedAmount: group.totalSavings > 0 ? group.totalSavings : null,
            onTap: () => openShopDetail(context, group.sellerId),
          ),
          VGapPx(12),
          _CartLineItemsBox(
            items: group.items,
            onIncrement: onIncrement,
            onDecrement: onDecrement,
            onRemove: onRemove,
          ),
          if (deliveryConfig.supportsPickup ||
              deliveryConfig.supportsDelivery) ...[
            VGapPx(12),
            CartSellerDeliverySelector(
              config: deliveryConfig,
              selection: resolvedSelection,
              onModeSelected: deliveryNotifier.setMode,
            ),
          ],
          if (isDelivery) ...[
            VGapPx(10),
            Row(
              children: [
                Icon(
                  LucideIcons.mapPin,
                  size: r.sp(13),
                  color: AppColors.homeNavActive,
                ),
                HGapPx(8),
                Expanded(
                  child: Text(
                    '$addressLabel · $addressLine',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
          VGapPx(12),
          Divider(height: 1, color: AppColors.border.withValues(alpha: 0.85)),
          VGapPx(12),
          _CartFulfillmentStatusRow(
            isDelivery: isDelivery,
            itemCount: group.itemCount,
            deliveryFee: deliveryFee,
          ),
          VGapPx(14),
          CartCheckoutButton(onTap: onCheckout),
        ],
      ),
    );
  }
}

class _CartStoreHeader extends StatelessWidget {
  const _CartStoreHeader({
    required this.sellerName,
    required this.locality,
    required this.totalAmount,
    required this.imageColor,
    required this.placeholderIcon,
    required this.onTap,
    this.imageUrl,
    this.savedAmount,
  });

  final String sellerName;
  final String locality;
  final int totalAmount;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final int? savedAmount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final logoSize = r.rw(52);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeCardImage(
            width: logoSize,
            height: logoSize,
            imageColor: imageColor,
            placeholderIcon: placeholderIcon,
            imageUrl: imageUrl,
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    HGapPx(8),
                    Text(
                      CartFormatters.inr(totalAmount),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavy,
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: r.sp(16),
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
                VGapPx(4),
                Text(
                  locality,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                if (savedAmount != null) ...[
                  VGapPx(6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Saved with offer',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      HGapPx(6),
                      Text(
                        CartFormatters.inr(savedAmount!),
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w700,
                          color: _cartAccent,
                        ),
                      ),
                      HGapPx(4),
                      Icon(
                        Icons.monetization_on_rounded,
                        size: r.sp(14),
                        color: const Color(0xFFF59E0B),
                      ),
                    ],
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

class _CartLineItemsBox extends StatelessWidget {
  const _CartLineItemsBox({
    required this.items,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final List<CartLineItem> items;
  final ValueChanged<String> onIncrement;
  final ValueChanged<String> onDecrement;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(10), r.rw(12), r.rh(10)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) ...[
              VGapPx(10),
              Divider(
                height: 1,
                color: AppColors.border.withValues(alpha: 0.6),
              ),
              VGapPx(10),
            ],
            CartLineItemRow(
              item: items[i],
              onIncrement: () => onIncrement(items[i].lineKey),
              onDecrement: () => onDecrement(items[i].lineKey),
              onRemove: () => onRemove(items[i].lineKey),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartFulfillmentStatusRow extends StatelessWidget {
  const _CartFulfillmentStatusRow({
    required this.isDelivery,
    required this.itemCount,
    required this.deliveryFee,
  });

  final bool isDelivery;
  final int itemCount;
  final int deliveryFee;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final label = isDelivery ? 'home delivery' : 'self pickup';
    final icon = isDelivery ? LucideIcons.bike : LucideIcons.store;
    final status = deliveryFee > 0
        ? 'incl. ${CartFormatters.inr(deliveryFee)} delivery'
        : '$itemCount ${itemCount == 1 ? 'item' : 'items'}';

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
              Icon(icon, size: r.sp(12), color: AppColors.searchChipText),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.searchChipText,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Icon(LucideIcons.circleCheck, size: r.sp(14), color: AppColors.success),
        HGapPx(6),
        Flexible(
          child: Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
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

class CartCheckoutButton extends StatelessWidget {
  const CartCheckoutButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusMd);
    const color = AppColors.homeNavActive;

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: r.rh(10)),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: color.withValues(alpha: 0.45), width: 1),
          ),
          child: Text(
            'Checkout',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}

class CartSellerDeliverySelector extends StatelessWidget {
  const CartSellerDeliverySelector({
    super.key,
    required this.config,
    required this.selection,
    required this.onModeSelected,
  });

  final CheckoutDeliveryConfig config;
  final CheckoutDeliverySelection selection;
  final ValueChanged<CheckoutDeliveryMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final options = <_SellerDeliveryChipData>[
      if (config.supportsPickup)
        _SellerDeliveryChipData(
          mode: CheckoutDeliveryMode.pickup,
          label: config.pickupLabel,
          icon: LucideIcons.store,
        ),
      if (config.supportsDelivery)
        _SellerDeliveryChipData(
          mode: CheckoutDeliveryMode.deliveryToAddress,
          label: config.deliveryLabel,
          icon: LucideIcons.truck,
        ),
    ];

    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) HGapPx(8),
          Expanded(
            child: _SellerDeliveryChip(
              data: options[i],
              selected: selection.mode == options[i].mode,
              onTap: () => onModeSelected(options[i].mode),
            ),
          ),
        ],
      ],
    );
  }
}

class _SellerDeliveryChipData {
  const _SellerDeliveryChipData({
    required this.mode,
    required this.label,
    required this.icon,
  });

  final CheckoutDeliveryMode mode;
  final String label;
  final IconData icon;
}

class _SellerDeliveryChip extends StatelessWidget {
  const _SellerDeliveryChip({
    required this.data,
    required this.selected,
    required this.onTap,
  });

  final _SellerDeliveryChipData data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(8),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.homeNavActive.withValues(alpha: 0.08)
                : AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(
              color: selected
                  ? AppColors.homeNavActive.withValues(alpha: 0.18)
                  : AppColors.border.withValues(alpha: 0.9),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                data.icon,
                size: r.sp(13),
                color: selected ? AppColors.homeNavActive : AppColors.textMuted,
              ),
              HGapPx(6),
              Flexible(
                child: Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.homeNavActive
                        : AppColors.textSecondary,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CartLineItemRow extends StatelessWidget {
  const CartLineItemRow({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartLineItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hasSavings = item.mrp > item.unitPrice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                '${item.quantity} X ${item.productName}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ),
            HGapPx(8),
            Text(
              CartFormatters.inr(item.lineTotal),
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
              ),
            ),
          ],
        ),
        VGapPx(8),
        Row(
          children: [
            CartQuantityStepper(
              quantity: item.quantity,
              onIncrement: onIncrement,
              onDecrement: onDecrement,
            ),
            if (hasSavings) ...[
              HGapPx(10),
              Text(
                'Saved ${CartFormatters.inr(item.lineSavings)}',
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w600,
                  color: _cartAccent,
                ),
              ),
            ],
            const Spacer(),
            GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.all(r.rw(4)),
                child: Icon(
                  LucideIcons.trash2,
                  size: r.sp(15),
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class CartQuantityStepper extends StatelessWidget {
  const CartQuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      height: r.rw(30),
      decoration: BoxDecoration(
        color: AppColors.homeNavActive.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(r.radiusSm),
        border: Border.all(
          color: AppColors.homeNavActive.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(icon: LucideIcons.minus, onTap: onDecrement),
          Container(
            width: r.rw(28),
            alignment: Alignment.center,
            child: Text(
              '$quantity',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavActive,
              ),
            ),
          ),
          _StepperButton(icon: LucideIcons.plus, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusSm),
        child: SizedBox(
          width: r.rw(30),
          height: r.rw(30),
          child: Icon(icon, size: r.sp(14), color: AppColors.homeNavActive),
        ),
      ),
    );
  }
}

class CartCouponCard extends StatelessWidget {
  const CartCouponCard({
    super.key,
    required this.applied,
    this.couponLabel,
    required this.onApply,
    this.onRemove,
  });

  final bool applied;
  final String? couponLabel;
  final VoidCallback onApply;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onApply,
      child: CartCardChrome(
        child: Row(
          children: [
            Container(
              width: r.rw(40),
              height: r.rw(40),
              decoration: BoxDecoration(
                color: (applied ? _cartAccent : AppColors.homeNavActive)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              child: Icon(
                LucideIcons.ticket,
                size: r.sp(18),
                color: applied ? _cartAccent : AppColors.homeNavActive,
              ),
            ),
            HGapPx(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    applied
                        ? (couponLabel ?? 'Coupon applied')
                        : 'Apply coupon',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    applied
                        ? 'Tap to remove coupon'
                        : 'Save more with available offers',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              applied ? 'Remove' : 'Apply',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: applied ? _cartAccent : AppColors.homeNavActive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CartBillDetails extends StatefulWidget {
  const CartBillDetails({
    super.key,
    required this.totalMrp,
    required this.subtotal,
    required this.totalSavings,
    required this.grandTotal,
    required this.itemCount,
    this.deliveryFees = 0,
  });

  final int totalMrp;
  final int subtotal;
  final int totalSavings;
  final int grandTotal;
  final int itemCount;
  final int deliveryFees;

  @override
  State<CartBillDetails> createState() => _CartBillDetailsState();
}

class _CartBillDetailsState extends State<CartBillDetails> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CartCardChrome(
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Bill details',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  CartFormatters.inr(widget.grandTotal),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeNavy,
                  ),
                ),
                HGapPx(6),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: r.sp(16),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                VGapPx(12),
                Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
                VGapPx(14),
                _SummaryRow(
                  label: 'Item total (${widget.itemCount})',
                  value: CartFormatters.inr(widget.totalMrp),
                ),
                if (widget.totalSavings > 0) ...[
                  VGapPx(10),
                  _SummaryRow(
                    label: 'Product discount',
                    value: '-${CartFormatters.inr(widget.totalSavings)}',
                    valueColor: _cartAccent,
                  ),
                ],
                VGapPx(10),
                _SummaryRow(
                  label: 'Subtotal',
                  value: CartFormatters.inr(widget.subtotal),
                ),
                if (widget.deliveryFees > 0) ...[
                  VGapPx(10),
                  _SummaryRow(
                    label: 'Delivery fees',
                    value: CartFormatters.inr(widget.deliveryFees),
                  ),
                ],
                VGapPx(14),
                Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
                VGapPx(14),
                Row(
                  children: [
                    Text(
                      'To pay',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      CartFormatters.inr(widget.grandTotal),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(18),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class CartEmptyState extends StatelessWidget {
  const CartEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: r.screenPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _EmptyCartIllustration(),
                    VGapPx(28),
                    Text(
                      'Empty Cart',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    VGapPx(10),
                    Text(
                      "Looks like you haven't added anything yet.\nStart exploring nearby shops!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                        height: 1.5,
                      ),
                    ),
                    VGapPx(28),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: r.rw(280)),
                      child: Column(
                        children: [
                          _EmptyCartCta(
                            label: 'Start Shopping',
                            onTap: () => context.go(AppRoutes.home),
                          ),
                          VGapPx(8),
                          _EmptyCartCta(
                            label: 'Browse Categories',
                            onTap: () => context.go(AppRoutes.categories),
                            outlined: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyCartCta extends StatelessWidget {
  const _EmptyCartCta({
    required this.label,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusXl);
    final color = AppColors.homeNavActive;

    return SizedBox(
      width: double.infinity,
      height: r.rh(44),
      child: Material(
        color: outlined ? Colors.transparent : color,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: outlined
                  ? Border.all(color: color.withValues(alpha: 0.16))
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w600,
                  color: outlined ? color : Colors.white,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCartIllustration extends StatelessWidget {
  const _EmptyCartIllustration();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(168);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.homeNavActive.withValues(alpha: 0.16),
                  AppColors.homeNavActive.withValues(alpha: 0.06),
                  AppColors.homeNavActive.withValues(alpha: 0),
                ],
                stops: const [0.32, 0.68, 1],
              ),
            ),
            child: const SizedBox.expand(),
          ),
          Container(
            width: r.rw(108),
            height: r.rw(108),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(
                color: AppColors.homeNavActive.withValues(alpha: 0.08),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.homeNavActive.withValues(alpha: 0.08),
                  blurRadius: r.rw(18),
                  offset: Offset(0, r.rh(6)),
                ),
              ],
            ),
            child: Icon(
              LucideIcons.shoppingBag,
              size: r.sp(42),
              color: AppColors.homeNavActive,
            ),
          ),
        ],
      ),
    );
  }
}

class CartOrderSummary extends StatelessWidget {
  const CartOrderSummary({
    super.key,
    required this.subtotal,
    required this.totalSavings,
    required this.grandTotal,
    this.itemCount = 0,
    this.totalMrp = 0,
  });

  final int subtotal;
  final int totalSavings;
  final int grandTotal;
  final int itemCount;
  final int totalMrp;

  @override
  Widget build(BuildContext context) {
    return CartBillDetails(
      totalMrp: totalMrp > 0 ? totalMrp : subtotal + totalSavings,
      subtotal: subtotal,
      totalSavings: totalSavings,
      grandTotal: grandTotal,
      itemCount: itemCount,
    );
  }
}
