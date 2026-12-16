import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/config/platform_features.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../profile/presentation/widgets/profile_widgets.dart';
import '../../../search/data/search_models.dart';
import '../../../search/presentation/widgets/search_premium_card.dart';
import 'home_card_image.dart';

class HomeSearchResultsWindow extends StatelessWidget {
  const HomeSearchResultsWindow({
    super.key,
    required this.query,
    required this.results,
    this.isLoading = false,
    this.errorMessage,
    this.onClose,
    this.onResultTap,
    this.onUnlockPremium,
    this.showPremiumUpsell = false,
    this.fullPage = false,
  });

  final String query;
  final List<SearchResultItem> results;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onClose;
  final ValueChanged<SearchResultItem>? onResultTap;
  final VoidCallback? onUnlockPremium;
  final bool showPremiumUpsell;

  /// Fills the page instead of floating as a card over it.
  final bool fullPage;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.42;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        constraints: fullPage
            ? const BoxConstraints.expand()
            : BoxConstraints(maxHeight: maxHeight),
        decoration: fullPage
            ? const BoxDecoration(color: AppColors.surface)
            : BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(r.rw(18)),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: r.rw(22),
                    offset: Offset(0, r.rh(8)),
                  ),
                ],
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(fullPage ? 16 : 14),
                r.rh(12),
                r.rw(6),
                fullPage ? r.rh(12) : r.rh(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isLoading
                          ? 'Searching…'
                          : errorMessage != null
                          ? 'Something went wrong'
                          : results.isEmpty
                          ? 'No matches'
                          : '${results.length} result${results.length == 1 ? '' : 's'}',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (!fullPage)
                    IconButton(
                      onPressed: onClose,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.x,
                        size: r.sp(16),
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border.withValues(alpha: 0.8)),
            if (isLoading)
              const SizedBox(height: 220, child: SkeletonListBody())
            else if (errorMessage != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(18),
                  r.rw(16),
                  r.rh(22),
                ),
                child: Column(
                  children: [
                    Icon(
                      LucideIcons.wifiOff,
                      size: r.sp(28),
                      color: AppColors.error,
                    ),
                    VGapPx(10),
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w400,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              )
            else if (results.isEmpty && fullPage)
              Expanded(
                child: ProfileEmptyState(
                  icon: LucideIcons.searchX,
                  title: 'No matches for "$query"',
                  subtitle: 'Try a nearby shop, product, or service.',
                ),
              )
            else if (results.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(18),
                  r.rw(16),
                  r.rh(22),
                ),
                child: Column(
                  children: [
                    Icon(
                      LucideIcons.searchX,
                      size: r.sp(28),
                      color: AppColors.textMuted,
                    ),
                    VGapPx(10),
                    Text(
                      'No matches for "$query"',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Try a nearby shop, product, or service.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: !fullPage,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.symmetric(vertical: r.rh(6)),
                  itemCount:
                      results.length +
                      (showPremiumUpsell && canBuyPremium ? 1 : 0),
                  separatorBuilder: (context, index) {
                    if (showPremiumUpsell &&
                        canBuyPremium &&
                        index == results.length - 1) {
                      return const SizedBox.shrink();
                    }
                    return Divider(
                      height: 1,
                      indent: r.rw(70),
                      color: AppColors.border.withValues(alpha: 0.7),
                    );
                  },
                  itemBuilder: (context, index) {
                    if (index >= results.length) {
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          r.rw(12),
                          r.rh(8),
                          r.rw(12),
                          r.rh(10),
                        ),
                        child: SearchPremiumCard(
                          onUnlockPremium: onUnlockPremium,
                        ),
                      );
                    }
                    final item = results[index];
                    return _ResultRow(
                      item: item,
                      onTap: () => onResultTap?.call(item),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.item, this.onTap});

  final SearchResultItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(44);
    final meta = [
      if (item.sellerRating > 0) '${item.sellerRating.toStringAsFixed(1)}★',
      item.distance,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: r.rw(16), vertical: r.rh(8)),
        child: Row(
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
                  if (item.isSponsored || item.badge != null) ...[
                    Wrap(
                      spacing: r.rw(6),
                      runSpacing: r.rh(4),
                      children: [
                        if (item.isSponsored) const _SponsoredChip(),
                        if (item.badge != null)
                          _MatchLabelChip(type: item.badge!),
                      ],
                    ),
                    VGapPx(4),
                  ],
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    '${item.sellerName} · $meta',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (item.specification.isNotEmpty) ...[
                    VGapPx(2),
                    Text(
                      item.specification,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            HGapPx(8),
            Text(
              item.price,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SponsoredChip extends StatelessWidget {
  const _SponsoredChip();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(6), vertical: r.rh(2)),
      decoration: BoxDecoration(
        color: AppColors.searchChipBg,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        'Sponsored',
        style: GoogleFonts.figtree(
          fontSize: r.sp(9),
          fontWeight: FontWeight.w700,
          color: AppColors.searchChipText,
        ),
      ),
    );
  }
}

class _MatchLabelChip extends StatelessWidget {
  const _MatchLabelChip({required this.type});

  final SearchResultBadgeType type;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final (bg, fg) = switch (type) {
      SearchResultBadgeType.exactMatch => (
        AppColors.searchBadgeGreenBg,
        AppColors.searchBadgeGreen,
      ),
      SearchResultBadgeType.topRatedSeller => (
        AppColors.searchBadgeOrangeBg,
        AppColors.searchBadgeOrange,
      ),
      SearchResultBadgeType.nearby => (
        AppColors.searchChipBg,
        AppColors.searchChipText,
      ),
      SearchResultBadgeType.bestseller => (
        AppColors.searchBadgeOrangeBg,
        AppColors.searchBadgeOrange,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(6), vertical: r.rh(2)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        searchBadgeLabel(type),
        style: GoogleFonts.figtree(
          fontSize: r.sp(9),
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
