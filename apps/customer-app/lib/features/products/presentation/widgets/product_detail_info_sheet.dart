import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/product_models.dart';

class ProductDetailInfoSheet extends StatelessWidget {
  const ProductDetailInfoSheet({super.key, required this.product});

  final ProductDetail product;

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
          Text(
            product.name,
            style: AppText.display(context).copyWith(fontSize: r.sp(20)),
          ),
          if (product.netQuantityDisplay.isNotEmpty) ...[
            VGapPx(4),
            Text(product.netQuantityDisplay, style: AppText.caption(context)),
          ],
          // Nothing to say about a product nobody has reviewed yet.
          if (product.rating > 0 || product.isVerified) ...[
            VGapPx(8),
            Row(
              children: [
                if (product.rating > 0) ...[
                  Row(
                    key: const Key('product-detail-rating'),
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: r.sp(14),
                        color: AppColors.success,
                      ),
                      HGapPx(3),
                      Text(
                        '${product.rating.toStringAsFixed(1)} (${product.reviewCountLabel})',
                        style: AppText.caption(context),
                      ),
                    ],
                  ),
                  HGapPx(12),
                ],
                if (product.isVerified) ...[
                  Icon(
                    Icons.verified_rounded,
                    size: r.sp(14),
                    color: AppColors.success,
                  ),
                  HGapPx(3),
                  Text('Verified', style: AppText.caption(context)),
                ],
              ],
            ),
          ],
          VGapPx(12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: r.rw(8),
            runSpacing: r.rh(4),
            children: [
              Text(
                product.salePrice,
                style: AppText.display(context).copyWith(fontSize: r.sp(22)),
              ),
              if (product.mrp != product.salePrice)
                Text.rich(
                  TextSpan(
                    text: 'MRP ',
                    children: [
                      TextSpan(
                        text: product.mrp,
                        style: const TextStyle(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ),
                  style: AppText.caption(context, color: AppColors.textMuted),
                ),
              if (product.savingsLabel.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(6),
                    vertical: r.rw(3),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.searchBadgeOrangeBg,
                    borderRadius: BorderRadius.circular(r.rw(6)),
                  ),
                  child: Text(
                    product.savingsLabel.replaceAll(' on MRP', ''),
                    style: AppText.caption(
                      context,
                      color: AppColors.searchBadgeOrange,
                    ).copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
          VGapPx(2),
          Text(
            'Inclusive of all taxes',
            style: AppText.caption(context, color: AppColors.textMuted),
          ),
          if (product.dealDuration != null) ...[
            VGapPx(12),
            _DealTimer(duration: product.dealDuration!),
          ],
        ],
      ),
    );
  }
}

/// The way into the seller's full product list.
class ProductDetailShopLink extends StatelessWidget {
  const ProductDetailShopLink({
    super.key,
    required this.product,
    required this.onOpenShop,
  });

  final ProductDetail product;
  final VoidCallback onOpenShop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Material(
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
