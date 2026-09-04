import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/product_models.dart';

class ProductDetailPriceHistory extends StatelessWidget {
  const ProductDetailPriceHistory({
    super.key,
    required this.entries,
    required this.isPremium,
    required this.onUpgrade,
  });

  final List<ProductPriceHistoryPoint> entries;
  final bool isPremium;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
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
            Text(
              'Price history',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w800,
              ),
            ),
            VGapPx(8),
            if (!isPremium)
              GestureDetector(
                onTap: onUpgrade,
                child: Row(
                  children: [
                    Icon(LucideIcons.lock, size: r.sp(16), color: AppColors.homeNavActive),
                    HGapPx(8),
                    Expanded(
                      child: Text(
                        'Premium members can compare seller prices over time',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (entries.isEmpty)
              Text(
                'No price history yet for this product',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  color: AppColors.textMuted,
                ),
              )
            else
              for (final entry in entries)
                Padding(
                  padding: EdgeInsets.only(bottom: r.rh(6)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${entry.effectiveFrom.toLocal().year}-${entry.effectiveFrom.toLocal().month.toString().padLeft(2, '0')}-${entry.effectiveFrom.toLocal().day.toString().padLeft(2, '0')}',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        entry.priceLabel,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
