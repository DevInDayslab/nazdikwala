import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/search_models.dart';

class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    super.key,
    required this.item,
    this.onTap,
    this.onVisitShop,
  });

  final SearchResultItem item;
  final VoidCallback? onTap;
  final VoidCallback? onVisitShop;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(84);
    final radius = BorderRadius.circular(r.radiusLg);
    // A result without a product is the shop itself.
    final isShop = item.productId == null;
    // Ads carry "View shop" where a price would be; the button says that.
    final price = item.price == 'View shop' ? '' : item.price;
    final subtitle = isShop
        ? item.category ?? item.specification
        : item.sellerName;
    final rating = item.sellerRating > 0
        ? '★ ${item.sellerRating.toStringAsFixed(1)}'
        : 'New';

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(r.rw(12)),
            child: Row(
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
                      if (item.isSponsored || item.badge != null) ...[
                        Wrap(
                          spacing: r.rw(6),
                          runSpacing: r.rh(4),
                          children: [
                            if (item.isSponsored)
                              _LabelChip(
                                label: 'Sponsored',
                                bg: AppColors.searchChipBg,
                                fg: AppColors.searchChipText,
                              ),
                            if (item.badge != null)
                              _ResultBadge(type: item.badge!),
                          ],
                        ),
                        VGapPx(6),
                      ],
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                          height: 1.2,
                        ),
                      ),
                      VGapPx(3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      VGapPx(3),
                      Text(
                        '$rating · ${item.distance}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              price,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(isShop ? 12 : 16),
                                fontWeight: FontWeight.w800,
                                color: isShop
                                    ? AppColors.brandOrange
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          HGapPx(8),
                          OutlinedButton(
                            onPressed: onVisitShop ?? onTap,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.brandOrange,
                              side: const BorderSide(
                                color: AppColors.brandOrange,
                              ),
                              shape: const StadiumBorder(),
                              padding: EdgeInsets.symmetric(
                                horizontal: r.rw(14),
                              ),
                              minimumSize: Size(0, r.rh(32)),
                              // Keeps the card compact; the whole card also
                              // opens the result.
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: GoogleFonts.figtree(
                                fontSize: r.sp(12),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Visit shop'),
                          ),
                        ],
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
  }
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({required this.type});

  final SearchResultBadgeType type;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (type) {
      SearchResultBadgeType.exactMatch => (
        searchBadgeLabel(type),
        AppColors.searchBadgeGreenBg,
        AppColors.searchBadgeGreen,
      ),
      SearchResultBadgeType.topRatedSeller => (
        searchBadgeLabel(type),
        AppColors.searchBadgeOrangeBg,
        AppColors.searchBadgeOrange,
      ),
      SearchResultBadgeType.nearby => (
        searchBadgeLabel(type),
        AppColors.searchChipBg,
        AppColors.searchChipText,
      ),
      SearchResultBadgeType.bestseller => (
        searchBadgeLabel(type),
        AppColors.searchBadgeOrangeBg,
        AppColors.searchBadgeOrange,
      ),
    };

    return _LabelChip(label: label, bg: bg, fg: fg);
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(3)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        label,
        style: GoogleFonts.figtree(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
