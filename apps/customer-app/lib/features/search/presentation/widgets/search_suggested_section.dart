import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/data/home_feed_models.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../shops/presentation/shop_navigation.dart';
import 'search_section_header.dart';

class SearchSuggestedSection extends StatelessWidget {
  const SearchSuggestedSection({
    super.key,
    required this.sellers,
    this.onSeeAll,
  });

  final List<HomeSellerItem> sellers;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (sellers.isEmpty) {
      return const SizedBox.shrink();
    }

    final r = context.r;
    final cardWidth = r.rw(260);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchSectionHeader(
          title: 'Suggested for you',
          actionLabel: 'See all',
          onAction: onSeeAll,
        ),
        VGapPx(12),
        SizedBox(
          height: r.rh(248),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            itemCount: sellers.length,
            separatorBuilder: (_, _) => HGapPx(12),
            itemBuilder: (context, index) {
              final seller = sellers[index];
              return SizedBox(
                width: cardWidth,
                child: SearchSuggestedCard(
                  item: seller,
                  onTap: () =>
                      openShopDetail(context, seller.shopId ?? seller.name),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class SearchSuggestedCard extends StatelessWidget {
  const SearchSuggestedCard({super.key, required this.item, this.onTap});

  final HomeSellerItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(20));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: radius,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: r.rw(12),
                offset: Offset(0, r.rh(4)),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Cover(item: item)),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.rw(12),
                    r.rh(10),
                    r.rw(12),
                    r.rh(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.mapPin,
                            size: r.sp(12),
                            color: AppColors.brandOrange,
                          ),
                          HGapPx(4),
                          Expanded(
                            child: Text(
                              '${item.distance} · ${item.category}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(11),
                                fontWeight: FontWeight.w600,
                                color: AppColors.homeNavActive,
                              ),
                            ),
                          ),
                        ],
                      ),
                      VGapPx(6),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      VGapPx(4),
                      Text(
                        item.offerLabel ?? 'Trusted nearby seller',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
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
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.item});

  final HomeSellerItem item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          children: [
            HomeCardImage(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              imageColor: item.imageColor,
              placeholderIcon: item.placeholderIcon,
              imageUrl: item.imageUrl,
              borderRadius: BorderRadius.zero,
            ),
            Positioned(
              top: r.rh(10),
              left: r.rw(10),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(10),
                  vertical: r.rh(5),
                ),
                decoration: BoxDecoration(
                  color: AppColors.homeNavActive,
                  borderRadius: BorderRadius.circular(r.rw(8)),
                ),
                child: Text(
                  (item.badgeLabel ?? item.category).toUpperCase(),
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(10),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.4,
                    height: 1,
                  ),
                ),
              ),
            ),
            Positioned(
              right: r.rw(10),
              bottom: r.rh(10),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(7),
                  vertical: r.rh(4),
                ),
                decoration: BoxDecoration(
                  color: AppColors.homeNavy.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(r.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: r.sp(12),
                      color: const Color(0xFFFBBF24),
                    ),
                    HGapPx(3),
                    Text(
                      item.rating.toStringAsFixed(1),
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(10),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
