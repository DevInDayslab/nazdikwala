import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../data/listing_models.dart';

/// A listing photo shown whole: a seller's picture is never cropped.
class ListingPhoto extends StatelessWidget {
  const ListingPhoto({super.key, this.url, this.radius, this.badge});

  final String? url;
  final double? radius;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => HomeCardImage(
      fit: BoxFit.contain,
      width: box.maxWidth,
      height: box.maxHeight,
      imageColor: AppColors.tile,
      placeholderIcon: LucideIcons.image,
      imageUrl: url,
      badge: badge,
      borderRadius: BorderRadius.circular(radius ?? context.r.radiusLg),
    ),
  );
}

/// The small label over a photo or beside a title.
class ListingTag extends StatelessWidget {
  const ListingTag(
    this.text, {
    super.key,
    this.color = AppColors.navy,
    this.background = AppColors.navySoft,
  });

  const ListingTag.free({super.key})
    : text = 'FREE',
      color = Colors.white,
      background = AppColors.success;

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rw(3)),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(r.rw(20)),
      ),
      child: Text(text, style: AppText.caption(context, color: color)),
    );
  }
}

/// Text always wraps in full, so cards grow instead of cutting titles off.
class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.listing,
    this.imageAspectRatio = 4 / 3,
  });

  final Listing listing;
  final double imageAspectRatio;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final muted = AppText.caption(context, color: AppColors.textSecondary);
    final distance = listing.distanceKm;
    return Semantics(
      button: true,
      label: '${listing.title}, ${listing.priceLabel}, ${listing.placeLabel}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r.radiusLg),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: () => context.push(AppRoutes.listingPath(listing.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: imageAspectRatio,
                child: ListingPhoto(
                  url: listing.images.firstOrNull,
                  radius: 0,
                  badge: listing.isFree ? const ListingTag.free() : null,
                ),
              ),
              Padding(
                padding: EdgeInsets.all(r.rw(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A free item says so once, on the photo badge.
                    if (!listing.isFree) ...[
                      Text(
                        listing.priceLabel,
                        style: AppText.price(context, color: AppColors.navy),
                      ),
                      VGapPx(2),
                    ],
                    Text(listing.title, style: AppText.label(context)),
                    VGapPx(4),
                    Text(
                      distance == null
                          ? listing.condition
                          : '${listing.condition} • $distance km',
                      style: muted,
                    ),
                    Text(listing.locality, style: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
