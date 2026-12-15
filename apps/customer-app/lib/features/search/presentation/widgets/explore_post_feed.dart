import 'package:flutter/foundation.dart' show kDebugMode;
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
    // One post per shop; its products are the carousel slides.
    final byShop = <String, List<SearchProductHit>>{};
    for (final hit in posts) {
      byShop.putIfAbsent(hit.vendor.id, () => []).add(hit);
    }
    final shops = byShop.values.toList();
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
        itemCount: shops.length + (footer == null ? 0 : 1),
        separatorBuilder: (_, _) => Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(14)),
          child: const Divider(height: 1, color: AppColors.border),
        ),
        itemBuilder: (context, index) {
          if (index == shops.length) return footer!;
          final slides = shops[index];
          final vendor = slides.first.vendor;
          return _Post(
            slides: slides,
            favorite: isFavorite(vendor),
            onOpenProduct: onOpenProduct,
            onOpenShop: () => onOpenShop(vendor),
            onFavorite: () => onFavorite(vendor),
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

/// Debug builds only: a sample photo for products and shops that have none,
/// so the feed can be judged with real pictures. Release builds never use it.
String? _debugPhoto(String seed, {int size = 800}) =>
    kDebugMode ? 'https://picsum.photos/seed/$seed/$size/$size' : null;

class _Post extends StatefulWidget {
  const _Post({
    required this.slides,
    required this.favorite,
    required this.onOpenProduct,
    required this.onOpenShop,
    required this.onFavorite,
  });

  final List<SearchProductHit> slides;
  final bool favorite;
  final ValueChanged<SearchProductHit> onOpenProduct;
  final VoidCallback onOpenShop;
  final VoidCallback onFavorite;

  @override
  State<_Post> createState() => _PostState();
}

class _PostState extends State<_Post> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  static String _price(DiscoveryProduct product) {
    final rupees = product.priceMinor / 100;
    return '₹${rupees == rupees.roundToDouble() ? rupees.round() : rupees.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final vendor = widget.slides.first.vendor;
    final current = widget.slides[_page];
    final product = current.product;
    // "Grocery · 100+ m": what the shop is, then how far.
    final sub = [
      if ((vendor.category ?? '').trim().isNotEmpty) vendor.category!.trim(),
      if ((vendor.distance ?? '').isNotEmpty) vendor.distance!,
    ].join('  •  ');

    Widget placeholder() => Icon(
      LucideIcons.package,
      size: r.rw(56),
      color: AppColors.navy.withValues(alpha: 0.35),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: widget.onOpenShop,
          child: Padding(
            padding: EdgeInsets.fromLTRB(r.rw(4), r.rh(4), r.rw(4), r.rh(10)),
            child: Row(
              children: [
                ShopAvatar(
                  url:
                      ApiUrlResolver.resolve(vendor.imageUrl) ??
                      _debugPhoto('shop-${vendor.id}', size: 200),
                  size: r.rw(46),
                ),
                SizedBox(width: r.rw(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vendor.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      if (sub.isNotEmpty)
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12.5),
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: r.sp(20),
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(18)),
            border: Border.all(color: AppColors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(r.rw(18)),
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _pages,
                    itemCount: widget.slides.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, i) {
                      final slide = widget.slides[i].product;
                      final image =
                          ApiUrlResolver.resolve(slide.imageUrl) ??
                          _debugPhoto(slide.id);
                      return GestureDetector(
                        onTap: () => widget.onOpenProduct(widget.slides[i]),
                        child: ColoredBox(
                          color: AppColors.navySoft,
                          child: image == null
                              ? Center(child: placeholder())
                              : Image.network(
                                  image,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      Center(child: placeholder()),
                                ),
                        ),
                      );
                    },
                  ),
                  if (widget.slides.length > 1)
                    Positioned(
                      top: r.rw(10),
                      right: r.rw(10),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(9),
                          vertical: r.rh(3),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_page + 1}/${widget.slides.length}',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (widget.slides.length > 1)
          Padding(
            padding: EdgeInsets.only(top: r.rh(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: i == _page ? 7 : 5,
                    height: i == _page ? 7 : 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _page
                          ? AppColors.brandOrange
                          : AppColors.navy.withValues(alpha: 0.2),
                    ),
                  ),
              ],
            ),
          ),
        Row(
          children: [
            IconButton(
              tooltip: widget.favorite ? 'Remove from saved' : 'Save shop',
              onPressed: widget.onFavorite,
              icon: Icon(
                widget.favorite ? Icons.favorite_rounded : LucideIcons.heart,
                size: r.sp(25),
                color: widget.favorite ? AppColors.error : AppColors.navy,
              ),
            ),
            IconButton(
              tooltip: 'Share',
              onPressed: () => shareLink(
                context,
                message: '${product.name} on Gloxal',
                link: ShareLinks.product(product.id),
                imageUrl: product.imageUrl,
              ),
              icon: Icon(
                LucideIcons.send,
                size: r.sp(23),
                color: AppColors.navy,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: widget.onOpenShop,
              child: Text(
                'Visit shop',
                style: GoogleFonts.figtree(
                  fontWeight: FontWeight.w800,
                  color: AppColors.brandOrange,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(r.rw(4), 0, r.rw(4), r.rh(6)),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${_price(product)}  ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandOrange,
                  ),
                ),
                TextSpan(text: product.name),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(14.5),
              color: AppColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}
