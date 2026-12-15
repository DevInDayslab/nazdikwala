import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_url_resolver.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/utils/share_link.dart';
import '../../../discovery/data/discovery_models.dart';
import '../../../stories/presentation/story_widgets.dart';

/// Explore's All tab: one big post per product from nearby shops, like an
/// Instagram feed. The shop sits on top, the picture fills the width, and
/// Save / Share / Visit sit underneath.
class ExplorePostFeed extends StatelessWidget {
  const ExplorePostFeed({
    super.key,
    required this.posts,
    required this.onOpenProduct,
    required this.onOpenShop,
    required this.isFavorite,
    required this.onFavorite,
    this.onRefresh,
    this.isLoading = false,
    this.footer,
  });

  final List<SearchProductHit> posts;
  final bool isLoading;
  final ValueChanged<SearchProductHit> onOpenProduct;
  final ValueChanged<DiscoveryVendor> onOpenShop;
  final bool Function(DiscoveryVendor vendor) isFavorite;
  final ValueChanged<DiscoveryVendor> onFavorite;
  final Future<void> Function()? onRefresh;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottom = r.rh(96) + MediaQuery.paddingOf(context).bottom;
    final Widget body;
    if (posts.isEmpty) {
      body = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: r.rh(320),
            child: Center(
              child: isLoading
                  ? const CircularProgressIndicator(color: AppColors.navy)
                  : Text(
                      'Nothing to show nearby yet.',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        color: AppColors.textSecondary,
                      ),
                    ),
            ),
          ),
        ],
      );
    } else {
      body = ListView.separated(
        key: const Key('explore-post-feed'),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(10), r.rw(12), bottom),
        itemCount: posts.length + (footer == null ? 0 : 1),
        separatorBuilder: (_, _) => SizedBox(height: r.rh(12)),
        itemBuilder: (context, index) {
          if (index == posts.length) return footer!;
          final hit = posts[index];
          return _Post(
            hit: hit,
            favorite: isFavorite(hit.vendor),
            onOpenProduct: () => onOpenProduct(hit),
            onOpenShop: () => onOpenShop(hit.vendor),
            onFavorite: () => onFavorite(hit.vendor),
          );
        },
      );
    }
    return RefreshIndicator(
      color: AppColors.navy,
      onRefresh: onRefresh ?? () async {},
      child: body,
    );
  }
}

class _Post extends StatelessWidget {
  const _Post({
    required this.hit,
    required this.favorite,
    required this.onOpenProduct,
    required this.onOpenShop,
    required this.onFavorite,
  });

  final SearchProductHit hit;
  final bool favorite;
  final VoidCallback onOpenProduct;
  final VoidCallback onOpenShop;
  final VoidCallback onFavorite;

  String get _price {
    final rupees = hit.product.priceMinor / 100;
    return '₹${rupees == rupees.roundToDouble() ? rupees.round() : rupees.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final product = hit.product;
    final vendor = hit.vendor;
    final image = ApiUrlResolver.resolve(product.imageUrl);
    final distance = vendor.distance;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onOpenShop,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(12),
                vertical: r.rh(8),
              ),
              child: Row(
                children: [
                  ShopAvatar(
                    url: ApiUrlResolver.resolve(vendor.imageUrl),
                    size: r.rw(32),
                  ),
                  SizedBox(width: r.rw(10)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vendor.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(14.5),
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        if (distance != null && distance.isNotEmpty)
                          Text(
                            distance,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(12),
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: onOpenProduct,
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: ColoredBox(
                color: AppColors.navySoft,
                child: image == null
                    ? Icon(
                        LucideIcons.package,
                        size: r.rw(56),
                        color: AppColors.navy.withValues(alpha: 0.35),
                      )
                    : Image.network(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          LucideIcons.package,
                          size: r.rw(56),
                          color: AppColors.navy.withValues(alpha: 0.35),
                        ),
                      ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(8), r.rw(4), r.rh(8)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14.5),
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        _price,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandOrange,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: favorite ? 'Remove from saved' : 'Save shop',
                  visualDensity: VisualDensity.compact,
                  onPressed: onFavorite,
                  icon: Icon(
                    favorite ? Icons.favorite_rounded : LucideIcons.heart,
                    size: r.sp(22),
                    color: favorite ? AppColors.error : AppColors.navy,
                  ),
                ),
                IconButton(
                  tooltip: 'Share',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => shareLink(
                    context,
                    message: '${product.name} on Gloxal',
                    link: ShareLinks.product(product.id),
                    imageUrl: product.imageUrl,
                  ),
                  icon: Icon(
                    LucideIcons.send,
                    size: r.sp(21),
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
