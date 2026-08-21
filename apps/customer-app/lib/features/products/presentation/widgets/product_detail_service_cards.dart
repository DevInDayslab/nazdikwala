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
  });

  final ProductDetail product;
  final ProductFulfillmentType fulfillment;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final selected =
        product.optionFor(fulfillment) ?? product.fulfillmentOptions.first;
    final deliveryTitle = product.hasDelivery
        ? 'Seller delivery'
        : 'Pickup only';
    final deliverySubtitle = fulfillment == ProductFulfillmentType.delivery
        ? selected.subtitle
        : product.seller.distance;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Row(
        children: [
          Expanded(
            child: _ServiceCard(
              icon: LucideIcons.packageX,
              title: product.returnPolicyLabel,
            ),
          ),
          HGapPx(10),
          Expanded(
            child: _ServiceCard(
              icon: fulfillment == ProductFulfillmentType.delivery
                  ? LucideIcons.zap
                  : LucideIcons.store,
              title: deliveryTitle,
              subtitle: deliverySubtitle,
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.icon, required this.title, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          Icon(icon, size: r.sp(26), color: AppColors.homeNavy),
          VGapPx(10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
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
              style: GoogleFonts.inter(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
