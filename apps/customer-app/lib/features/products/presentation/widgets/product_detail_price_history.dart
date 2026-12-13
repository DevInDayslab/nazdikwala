import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/config/platform_features.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../data/product_models.dart';

class ProductDetailPriceHistory extends StatelessWidget {
  const ProductDetailPriceHistory({
    super.key,
    required this.entries,
    required this.isPremium,
    required this.onUpgrade,
    this.nearbySellers = const [],
    this.onOpenSeller,
  });

  final List<ProductPriceHistoryPoint> entries;
  final List<NearbySkuSeller> nearbySellers;
  final bool isPremium;
  final VoidCallback onUpgrade;
  final ValueChanged<NearbySkuSeller>? onOpenSeller;

  @override
  Widget build(BuildContext context) {
    if (!isPremium && !canBuyPremium) return const SizedBox.shrink();
    final r = context.r;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(r.rw(14)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isPremium)
              InkWell(
                onTap: onUpgrade,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: r.rw(18),
                      backgroundColor: AppColors.searchBadgeOrangeBg,
                      child: Icon(
                        LucideIcons.chartLine,
                        size: r.sp(17),
                        color: AppColors.searchBadgeOrange,
                      ),
                    ),
                    HGapPx(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Price history', style: AppText.title(context)),
                          Text(
                            'Premium members can compare seller prices over time',
                            style: AppText.caption(context),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.lock,
                      size: r.sp(16),
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              )
            else ...[
              Text('Price history', style: AppText.title(context)),
              VGapPx(8),
            ],
            if (!isPremium)
              const SizedBox.shrink()
            else if (entries.isEmpty)
              Text(
                'No price history yet for this product',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  color: AppColors.textMuted,
                ),
              )
            else
              ..._premiumHistory(r),
            if (isPremium && nearbySellers.isNotEmpty) ...[
              VGapPx(14),
              Text(
                'Nearby sellers',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w800,
                ),
              ),
              VGapPx(8),
              for (final seller in nearbySellers)
                Padding(
                  padding: EdgeInsets.only(bottom: r.rh(8)),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onOpenSeller == null
                          ? null
                          : () => onOpenSeller!(seller),
                      borderRadius: BorderRadius.circular(r.radiusMd),
                      child: Ink(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(10),
                          vertical: r.rh(8),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.homeBg,
                          borderRadius: BorderRadius.circular(r.radiusMd),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seller.vendorName,
                                    style: GoogleFonts.figtree(
                                      fontSize: r.sp(13),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  VGapPx(2),
                                  Text(
                                    seller.distanceLabel,
                                    style: GoogleFonts.figtree(
                                      fontSize: r.sp(12),
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              seller.priceLabel,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(13),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _premiumHistory(AppResponsive r) {
    final chronological = [...entries]
      ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    final prices = chronological.map((entry) => entry.priceMinor).toList();
    final high = prices.reduce((a, b) => a > b ? a : b);
    final low = prices.reduce((a, b) => a < b ? a : b);
    final current = chronological.last;
    final previous = chronological.length > 1
        ? chronological[chronological.length - 2]
        : null;

    return [
      Text(
        'High ${_rupee(high)}  ·  Low ${_rupee(low)}',
        style: GoogleFonts.figtree(
          fontSize: r.sp(12),
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      if (previous != null) ...[
        VGapPx(4),
        Text(
          'Now ${current.priceLabel}  ·  was ${previous.priceLabel}',
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            color: AppColors.textSecondary,
          ),
        ),
      ],
      VGapPx(10),
      for (final entry in chronological)
        Padding(
          padding: EdgeInsets.only(bottom: r.rh(6)),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _dateLabel(entry.effectiveFrom),
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                entry.priceLabel,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (entry.mrpLabel.isNotEmpty) ...[
                HGapPx(8),
                Text(
                  'MRP ${entry.mrpLabel}',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
    ];
  }

  static String _rupee(int minor) => '₹${(minor / 100).round()}';

  static String _dateLabel(DateTime value) {
    final local = value.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  }
}
