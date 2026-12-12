import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';
import '../../data/checkout_delivery_models.dart';
import 'cart_widgets.dart';

class CheckoutHeader extends StatelessWidget {
  const CheckoutHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(bottom: 4),
      child: Row(
        children: [
          AppBackButton(onPressed: onBack),
          SizedBox(width: r.headerBackGap),
          Expanded(
            child: Text(
              'Checkout',
              style: AppText.display(context).copyWith(fontSize: r.sp(22)),
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutCard extends StatelessWidget {
  const CheckoutCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: padding ?? EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
      ),
      child: child,
    );
  }
}

class CheckoutOrderSummaryCard extends StatelessWidget {
  const CheckoutOrderSummaryCard({
    super.key,
    required this.group,
    this.onIncrement,
    this.onDecrement,
    this.isWishlisted,
    this.onToggleWishlist,
  });

  final CartSellerGroup group;

  /// Both take the line key. Without them the card is read-only.
  final ValueChanged<String>? onIncrement;
  final ValueChanged<String>? onDecrement;

  final bool Function(CartLineItem item)? isWishlisted;
  final ValueChanged<CartLineItem>? onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(14), r.rh(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: r.rw(36),
                height: r.rw(36),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(r.rw(10)),
                ),
                child: Icon(
                  LucideIcons.shoppingBag,
                  size: r.sp(17),
                  color: AppColors.navy,
                ),
              ),
              HGapPx(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order summary',
                      style: AppText.title(context, color: AppColors.navy),
                    ),
                    Text(
                      '${group.itemCount} ${group.itemCount == 1 ? 'item' : 'items'} from ${group.sellerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption(
                        context,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          VGapPx(6),
          for (final item in group.items) ...[
            Divider(
              height: r.rh(20),
              color: AppColors.border.withValues(alpha: 0.6),
            ),
            _line(context, item),
          ],
        ],
      ),
    );
  }

  Widget _line(BuildContext context, CartLineItem item) {
    final r = context.r;
    final imageSize = r.rw(68);
    final saved = isWishlisted?.call(item) ?? false;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeCardImage(
          width: imageSize,
          height: imageSize,
          imageColor: item.imageColor,
          placeholderIcon: item.placeholderIcon,
          imageUrl: item.imageUrl,
          borderRadius: BorderRadius.circular(r.radiusMd),
        ),
        HGapPx(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.productName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.label(context, color: AppColors.textPrimary),
              ),
              VGapPx(4),
              Wrap(
                spacing: r.rw(6),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    CartFormatters.inr(item.lineTotal),
                    style: AppText.title(context, color: AppColors.navy),
                  ),
                  if (item.lineSavings > 0)
                    Text(
                      CartFormatters.inr(item.mrp * item.quantity),
                      style: AppText.caption(
                        context,
                        color: AppColors.textMuted,
                      ).copyWith(decoration: TextDecoration.lineThrough),
                    ),
                ],
              ),
              if (item.lineSavings > 0)
                Text(
                  'You save ${CartFormatters.inr(item.lineSavings)}',
                  style: AppText.caption(context, color: AppColors.promoGreen),
                ),
              if (onToggleWishlist != null)
                InkWell(
                  key: Key('checkout-wishlist-${item.productId}'),
                  onTap: () => onToggleWishlist!(item),
                  borderRadius: BorderRadius.circular(r.radiusSm),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: r.rh(6)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          saved ? Icons.favorite : LucideIcons.heart,
                          size: r.sp(14),
                          color: saved
                              ? AppColors.brandOrange
                              : AppColors.textSecondary,
                        ),
                        HGapPx(5),
                        Flexible(
                          child: Text(
                            saved ? 'In wishlist' : 'Add to wishlist',
                            style: AppText.caption(
                              context,
                              color: saved
                                  ? AppColors.brandOrange
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (onIncrement != null && onDecrement != null) ...[
          HGapPx(8),
          CartQuantityStepper(
            quantity: item.quantity,
            onIncrement: () => onIncrement!(item.lineKey),
            onDecrement: () => onDecrement!(item.lineKey),
          ),
        ],
      ],
    );
  }
}

class CheckoutDeliveryOptionCard extends StatelessWidget {
  const CheckoutDeliveryOptionCard({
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
    final options = <_DeliveryOptionData>[
      if (config.supportsPickup)
        _DeliveryOptionData(
          mode: CheckoutDeliveryMode.pickup,
          title: config.pickupLabel,
          subtitle: config.pickupSubtitle,
          icon: LucideIcons.store,
        ),
      if (config.supportsDelivery)
        _DeliveryOptionData(
          mode: CheckoutDeliveryMode.deliveryToAddress,
          title: config.deliveryLabel,
          subtitle: config.deliverySubtitle,
          icon: LucideIcons.truck,
        ),
    ];

    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delivery option',
            style: AppText.title(context, color: AppColors.textPrimary),
          ),
          VGapPx(12),
          _CheckoutDeliveryOptionRow(
            options: options,
            selection: selection,
            onModeSelected: onModeSelected,
          ),
        ],
      ),
    );
  }
}

class _CheckoutDeliveryOptionRow extends StatelessWidget {
  const _CheckoutDeliveryOptionRow({
    required this.options,
    required this.selection,
    required this.onModeSelected,
  });

  final List<_DeliveryOptionData> options;
  final CheckoutDeliverySelection selection;
  final ValueChanged<CheckoutDeliveryMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    _DeliveryOptionData? selected;
    for (final option in options) {
      if (option.mode == selection.mode) selected = option;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(r.rw(4)),
          decoration: BoxDecoration(
            color: AppColors.navySoft,
            borderRadius: BorderRadius.circular(r.rw(999)),
          ),
          child: Row(
            children: [
              for (final option in options)
                Expanded(
                  child: _CheckoutDeliveryOptionTile(
                    option: option,
                    isSelected: selection.mode == option.mode,
                    onTap: () => onModeSelected(option.mode),
                  ),
                ),
            ],
          ),
        ),
        if (selected != null) ...[
          VGapPx(10),
          Text(
            selected.title,
            style: AppText.label(context, color: AppColors.navy),
          ),
          VGapPx(2),
          Text(
            selected.subtitle,
            style: AppText.caption(context, color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }
}

class _CheckoutDeliveryOptionTile extends StatelessWidget {
  const _CheckoutDeliveryOptionTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final _DeliveryOptionData option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = isSelected ? Colors.white : AppColors.navy;
    final label = option.mode == CheckoutDeliveryMode.pickup
        ? 'Pickup'
        : 'Delivery';

    return Semantics(
      button: true,
      selected: isSelected,
      label: option.title,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: r.rh(40),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(r.rw(999)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(option.icon, size: r.sp(16), color: color),
              HGapPx(6),
              Text(label, style: AppText.label(context, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeliveryOptionData {
  const _DeliveryOptionData({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final CheckoutDeliveryMode mode;
  final String title;
  final String subtitle;
  final IconData icon;
}

class CheckoutFastDeliveryCard extends StatelessWidget {
  const CheckoutFastDeliveryCard({
    super.key,
    required this.enabled,
    required this.surcharge,
    required this.onChanged,
  });

  final bool enabled;
  final int surcharge;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(12)),
      child: Row(
        children: [
          Container(
            width: r.rw(34),
            height: r.rw(34),
            decoration: BoxDecoration(
              color: AppColors.promoGreenBg,
              borderRadius: BorderRadius.circular(r.radiusSm),
            ),
            child: Icon(
              LucideIcons.zap,
              size: r.sp(16),
              color: AppColors.promoGreen,
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fast delivery',
                  style: AppText.label(context, color: AppColors.textPrimary),
                ),
                VGapPx(2),
                Text(
                  surcharge > 0
                      ? 'Priority handling · +${CartFormatters.inr(surcharge)}'
                      : 'Priority handling · arrives sooner',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption(context, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: AppColors.homeNavActive,
          ),
        ],
      ),
    );
  }
}

/// Where the order is going, or where to collect it.
class CheckoutAddressCard extends StatelessWidget {
  const CheckoutAddressCard({
    super.key,
    required this.addressLine,
    this.onChange,
    this.hasAddress = true,
    this.title = 'Delivering to',
    this.icon = LucideIcons.mapPin,
  });

  final String title;
  final IconData icon;
  final String addressLine;
  final VoidCallback? onChange;
  final bool hasAddress;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    // A strip pinned above the pay bar, so it stays in view while scrolling.
    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(10), r.rw(8), r.rh(10)),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: r.rw(40),
            height: r.rw(40),
            decoration: BoxDecoration(
              color: AppColors.tile,
              borderRadius: BorderRadius.circular(r.rw(12)),
            ),
            child: Icon(icon, size: r.sp(18), color: AppColors.navy),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title(context),
                ),
                VGapPx(2),
                Text(
                  hasAddress ? addressLine : 'Add a saved address for delivery',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption(context, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (onChange != null)
            TextButton(
              onPressed: onChange,
              child: Text(
                hasAddress ? 'Change' : 'Add',
                style: AppText.label(context, color: AppColors.homeNavActive),
              ),
            ),
        ],
      ),
    );
  }
}

class CheckoutDeliveryFeeCard extends StatelessWidget {
  const CheckoutDeliveryFeeCard({
    super.key,
    required this.deliveryFee,
    this.fastDeliveryEnabled = false,
    this.fastDeliverySurcharge = 0,
  });

  final int deliveryFee;
  final bool fastDeliveryEnabled;
  final int fastDeliverySurcharge;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final standardFee =
        deliveryFee - (fastDeliveryEnabled ? fastDeliverySurcharge : 0);

    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.truck,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
              HGapPx(8),
              Text(
                'Delivery Fee',
                style: AppText.title(context, color: AppColors.textPrimary),
              ),
            ],
          ),
          VGapPx(10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Standard delivery',
                  style: AppText.body(context, color: AppColors.textMuted),
                ),
              ),
              Text(
                CartFormatters.inr(standardFee),
                style: AppText.title(context, color: AppColors.textSecondary),
              ),
            ],
          ),
          if (fastDeliveryEnabled && fastDeliverySurcharge > 0) ...[
            VGapPx(8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Fast delivery',
                    style: AppText.body(context, color: AppColors.textMuted),
                  ),
                ),
                Text(
                  CartFormatters.inr(fastDeliverySurcharge),
                  style: AppText.title(context, color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
