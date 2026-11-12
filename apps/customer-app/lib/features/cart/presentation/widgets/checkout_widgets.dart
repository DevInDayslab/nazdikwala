import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../data/cart_formatters.dart';
import '../../data/cart_models.dart';
import '../../data/checkout_delivery_models.dart';

class CheckoutHeader extends StatelessWidget {
  const CheckoutHeader({
    super.key,
    required this.onBack,
  });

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
              style: GoogleFonts.inter(
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const CheckoutSecureBadge(),
        ],
      ),
    );
  }
}

class CheckoutSecureBadge extends StatelessWidget {
  const CheckoutSecureBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(8),
        vertical: r.rh(5),
      ),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusSm),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.lock,
            size: r.sp(11),
            color: AppColors.textSecondary,
          ),
          HGapPx(4),
          Text(
            '100% Secure',
            style: GoogleFonts.inter(
              fontSize: r.sp(10),
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutCard extends StatelessWidget {
  const CheckoutCard({
    super.key,
    required this.child,
    this.padding,
  });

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
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: child,
    );
  }
}

class CheckoutOrderSummaryCard extends StatelessWidget {
  const CheckoutOrderSummaryCard({
    super.key,
    required this.group,
  });

  final CartSellerGroup group;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Order Summary',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                CartFormatters.inr(group.itemTotal),
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          VGapPx(4),
          Text(
            '${group.itemCount} ${group.itemCount == 1 ? 'item' : 'items'} from ${group.sellerName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(12),
          ...group.items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == group.items.length - 1;
            final imageSize = r.rw(48);

            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeCardImage(
                      width: imageSize,
                      height: imageSize,
                      imageColor: item.imageColor,
                      placeholderIcon: item.placeholderIcon,
                      imageUrl: item.imageUrl,
                      borderRadius: BorderRadius.circular(r.radiusSm),
                    ),
                    HGapPx(10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          VGapPx(4),
                          Text(
                            'Qty ${item.quantity} × ${CartFormatters.inr(item.unitPrice)}',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    HGapPx(8),
                    Text(
                      CartFormatters.inr(item.lineTotal),
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (!isLast) ...[
                  VGapPx(10),
                  Divider(
                    height: 1,
                    color: AppColors.border.withValues(alpha: 0.6),
                  ),
                  VGapPx(10),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class CheckoutSavingsBanner extends StatelessWidget {
  const CheckoutSavingsBanner({
    super.key,
    required this.savings,
  });

  final int savings;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(10),
      ),
      decoration: BoxDecoration(
        color: AppColors.promoGreenBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(
          color: AppColors.promoGreen.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.badgePercent,
            size: r.sp(16),
            color: AppColors.promoGreen,
          ),
          HGapPx(8),
          Expanded(
            child: Text(
              'You save ${CartFormatters.inr(savings)} on this order',
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.promoGreen,
              ),
            ),
          ),
        ],
      ),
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
    final r = context.r;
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
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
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
    final hasSplit = options.length > 1;
    final anySelected = options.any((o) => selection.mode == o.mode);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(
          color: anySelected
              ? AppColors.homeNavActive
              : AppColors.border.withValues(alpha: 0.85),
          width: anySelected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (hasSplit && i > 0)
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.border.withValues(alpha: 0.85),
                  ),
                Expanded(
                  child: _CheckoutDeliveryOptionTile(
                    option: options[i],
                    isSelected: selection.mode == options[i].mode,
                    onTap: () => onModeSelected(options[i].mode),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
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

    return Material(
      color: isSelected
          ? AppColors.homeNavActive.withValues(alpha: 0.06)
          : AppColors.homeBg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: r.rw(30),
                    height: r.rw(30),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.homeNavActive.withValues(alpha: 0.1)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(r.radiusSm),
                    ),
                    child: Icon(
                      option.icon,
                      size: r.sp(15),
                      color: isSelected
                          ? AppColors.homeNavActive
                          : AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  _DeliveryRadio(selected: isSelected),
                ],
              ),
              VGapPx(8),
              Text(
                option.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              VGapPx(2),
              Text(
                option.subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  height: 1.3,
                ),
              ),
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

class _DeliveryRadio extends StatelessWidget {
  const _DeliveryRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: r.rw(18),
      height: r.rw(18),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.homeNavActive : AppColors.border,
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: r.rw(8),
                height: r.rw(8),
                decoration: const BoxDecoration(
                  color: AppColors.homeNavActive,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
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
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(12),
      ),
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
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(2),
                Text(
                  surcharge > 0
                      ? 'Priority handling · +${CartFormatters.inr(surcharge)}'
                      : 'Priority handling · arrives sooner',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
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

class CheckoutAddressCard extends StatelessWidget {
  const CheckoutAddressCard({
    super.key,
    required this.addressLine,
    required this.onChange,
    this.hasAddress = true,
  });

  final String addressLine;
  final VoidCallback onChange;
  final bool hasAddress;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.mapPin,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
              HGapPx(8),
              Expanded(
                child: Text(
                  'Delivering to Address',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: onChange,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  hasAddress ? 'Change' : 'Add',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeNavActive,
                  ),
                ),
              ),
            ],
          ),
          VGapPx(8),
          Text(
            hasAddress ? addressLine : 'Add a saved address for delivery',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              height: 1.45,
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
    final standardFee = deliveryFee - (fastDeliveryEnabled ? fastDeliverySurcharge : 0);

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
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          VGapPx(10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Standard delivery',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Text(
                CartFormatters.inr(standardFee),
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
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
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  CartFormatters.inr(fastDeliverySurcharge),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
