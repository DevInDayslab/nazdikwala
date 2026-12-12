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
    this.onChatSeller,
  });

  final SearchResultItem item;
  final VoidCallback? onTap;
  final VoidCallback? onChatSeller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(88);
    final radius = BorderRadius.circular(r.radiusLg);

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: r.rw(8),
                  offset: Offset(0, r.rh(2)),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(r.rw(12)),
              child: Row(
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
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        VGapPx(4),
                        Text(
                          item.specification,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w400,
                            color: AppColors.textMuted,
                          ),
                        ),
                        VGapPx(8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                item.price,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(16),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            _ChatSellerButton(onPressed: onChatSeller),
                          ],
                        ),
                        VGapPx(4),
                        Text(
                          '${item.sellerName} · ${item.sellerRating.toStringAsFixed(1)}★ · ${item.distance}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w400,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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

class _ChatSellerButton extends StatelessWidget {
  const _ChatSellerButton({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.homeNavActive,
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(7),
          ),
          child: Text(
            'Chat Seller',
            style: GoogleFonts.figtree(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
