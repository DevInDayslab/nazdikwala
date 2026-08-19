import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/search_models.dart';

class ExplorePostCard extends StatelessWidget {
  const ExplorePostCard({super.key, required this.tile, this.onTap});

  final ExploreTile tile;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final overlay = tile.overlayText;
    final meta = tile.headerMeta;
    final radius = BorderRadius.circular(r.radiusLg);

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(6), r.rw(12), r.rh(14)),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ExplorePostHeader(tile: tile, title: tile.headerTitle, meta: meta),
            VGapPx(10),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final imageHeight = r.rh(280);
                return ClipRRect(
                  borderRadius: radius,
                  child: Column(
                    children: [
                      SizedBox(
                        width: width,
                        height: imageHeight,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            HomeCardImage(
                              width: width,
                              height: imageHeight,
                              imageColor: tile.imageColor,
                              placeholderIcon: tile.placeholderIcon,
                              imageUrl: tile.imageUrl,
                              borderRadius: BorderRadius.zero,
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0x99000000),
                                  ],
                                  stops: [0.5, 1],
                                ),
                              ),
                            ),
                            if (overlay != null && overlay.isNotEmpty)
                              Positioned(
                                left: r.rw(14),
                                right: r.rw(14),
                                bottom: r.rh(14),
                                child: Text(
                                  overlay,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(
                                      tile.kind == ExploreTileKind.product
                                          ? 28
                                          : 20,
                                    ),
                                    fontWeight: FontWeight.w800,
                                    color: tile.kind == ExploreTileKind.product
                                        ? const Color(0xFFFACC15)
                                        : Colors.white,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      ColoredBox(
                        color: AppColors.homeNavy,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(16),
                            vertical: r.rh(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tile.ctaText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(14),
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronRight,
                                size: r.sp(18),
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ExplorePostHeader extends StatelessWidget {
  const _ExplorePostHeader({
    required this.tile,
    required this.title,
    this.meta,
  });

  final ExploreTile tile;
  final String title;
  final String? meta;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(36);

    return Row(
      children: [
        ClipOval(
          child: HomeCardImage(
            width: avatarSize,
            height: avatarSize,
            imageColor: tile.imageColor,
            placeholderIcon: tile.placeholderIcon,
            imageUrl: tile.imageUrl,
            borderRadius: BorderRadius.zero,
          ),
        ),
        HGapPx(10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.15,
                ),
              ),
              if (meta != null) ...[
                VGapPx(2),
                Text(
                  meta!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.15,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
