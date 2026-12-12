import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/product_models.dart';

class ProductDetailServiceCards extends StatelessWidget {
  const ProductDetailServiceCards({
    super.key,
    required this.product,
    required this.fulfillment,
    this.onOpenDirections,
  });

  final ProductDetail product;
  final ProductFulfillmentType fulfillment;
  final VoidCallback? onOpenDirections;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isPickup = fulfillment == ProductFulfillmentType.pickup;
    final away = product.seller.distance;
    // An unknown distance arrives as zero.
    final distance = RegExp(r'^0(\.0+)?\s*k?m\b').hasMatch(away) ? null : away;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _ServiceCard(
                icon: LucideIcons.packageX,
                title: product.returnPolicyLabel,
              ),
            ),
            HGapPx(10),
            Expanded(
              child: isPickup
                  ? _ServiceCard(
                      key: const Key('product-detail-directions'),
                      icon: LucideIcons.navigation,
                      title: 'Directions',
                      subtitle: distance,
                      onTap: onOpenDirections,
                    )
                  : _ServiceCard(
                      icon: LucideIcons.zap,
                      title: product.hasDelivery
                          ? 'Seller delivery'
                          : 'Pickup only',
                      subtitle: distance,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    final card = Container(
      padding: EdgeInsets.all(r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: r.rw(20),
            backgroundColor: AppColors.tile,
            child: Icon(icon, size: r.sp(19), color: AppColors.homeNavy),
          ),
          VGapPx(8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            VGapPx(4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: card,
      ),
    );
  }
}
