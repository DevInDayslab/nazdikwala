import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/product_models.dart';

class ProductDetailInfoSheet extends StatelessWidget {
  const ProductDetailInfoSheet({
    super.key,
    required this.product,
    required this.onOpenShop,
  });

  final ProductDetail product;
  final VoidCallback onOpenShop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: r.rh(8)),
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(20),
        r.screenPadding.right,
        r.rh(16),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.rw(28))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(16),
            offset: Offset(0, -r.rh(4)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                key: const Key('product-detail-rating'),
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(8),
                  vertical: r.rh(4),
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF6EE),
                  borderRadius: BorderRadius.circular(r.radiusXl),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: r.sp(13),
                      color: AppColors.promoGreen,
                    ),
                    HGapPx(4),
                    Text(
                      '${product.rating.toStringAsFixed(1)} (${product.reviewCountLabel})',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (product.isVerified) ...[
                HGapPx(8),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(8),
                    vertical: r.rh(4),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.promoGreenBg,
                    borderRadius: BorderRadius.circular(r.radiusXl),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: r.sp(12),
                        color: AppColors.promoGreen,
                      ),
                      HGapPx(4),
                      Text(
                        'Verified',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.promoGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          VGapPx(12),
          Text(
            product.name,
            style: GoogleFonts.figtree(
              fontSize: r.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          VGapPx(6),
          Text(
            product.netQuantityDisplay,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          VGapPx(14),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(12),
              vertical: r.rh(8),
            ),
            decoration: BoxDecoration(
              color: AppColors.promoNearYou,
              borderRadius: BorderRadius.circular(r.rw(10)),
            ),
            child: Text(
              product.salePrice,
              style: GoogleFonts.figtree(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          VGapPx(8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: r.rw(8),
            children: [
              Text(
                'MRP ${product.mrp} (incl. of all taxes)',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              if (product.savingsLabel.isNotEmpty)
                Text(
                  product.savingsLabel,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w800,
                    color: AppColors.promoGreen,
                  ),
                ),
            ],
          ),
          if (product.dealDuration != null) ...[
            VGapPx(12),
            _DealTimer(duration: product.dealDuration!),
          ],
          VGapPx(16),
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
              side: BorderSide(color: AppColors.border.withValues(alpha: 0.9)),
            ),
            child: InkWell(
              onTap: onOpenShop,
              borderRadius: BorderRadius.circular(r.radiusLg),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(12),
                  vertical: r.rh(10),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(r.rw(20)),
                      child: HomeCardImage(
                        width: r.rw(40),
                        height: r.rw(40),
                        imageColor: product.seller.imageColor,
                        placeholderIcon: product.seller.placeholderIcon,
                        imageUrl: product.seller.imageUrl,
                        borderRadius: BorderRadius.circular(r.rw(20)),
                      ),
                    ),
                    HGapPx(12),
                    Expanded(
                      child: Text(
                        'View all ${product.seller.name} products',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: r.sp(18),
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DealTimer extends StatefulWidget {
  const _DealTimer({required this.duration});

  final Duration duration;

  @override
  State<_DealTimer> createState() => _DealTimerState();
}

class _DealTimerState extends State<_DealTimer> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.duration;
    if (_remaining > Duration.zero) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          if (_remaining > Duration.zero) {
            _remaining -= const Duration(seconds: 1);
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hours = _remaining.inHours.remainder(24).toString().padLeft(2, '0');
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(10)),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(r.radiusMd),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.clock, size: r.sp(14), color: AppColors.brandOrange),
          HGapPx(8),
          Text(
            'Deal expires in',
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            '$hours:$minutes:$seconds',
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w800,
              color: AppColors.brandOrange,
            ),
          ),
        ],
      ),
    );
  }
}
