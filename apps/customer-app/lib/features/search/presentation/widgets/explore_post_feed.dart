import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_url_resolver.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/utils/share_link.dart';
import '../../../discovery/data/discovery_models.dart';
import '../../../profile/application/profile_provider.dart';
import '../../../profile/data/profile_models.dart';
import '../../../profile/presentation/widgets/wishlist_widgets.dart';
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
  final _pages = PageController(viewportFraction: 0.92);
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// What goes out with the link when a post is shared.
  static String _caption(DiscoveryProduct product, String shop) =>
      '${product.name} • ${_money(product.priceMinor)}\nFrom $shop on Gloxal';

  static String _money(int minor) {
    final rupees = minor / 100;
    return '₹${rupees == rupees.roundToDouble() ? rupees.round() : rupees.toStringAsFixed(2)}';
  }

  /// "5m", "3h", "2d", "1w": when the newest product was added.
  String? get _age {
    var newest = widget.slides
        .map((hit) => hit.product.createdAt)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    // Debug builds show a made-up age so the layout can be judged.
    newest ??= kDebugMode
        ? DateTime.now().subtract(
            Duration(hours: 2 + widget.slides.first.vendor.id.hashCode % 200),
          )
        : null;
    if (newest == null) return null;
    final since = DateTime.now().difference(newest);
    if (since.inMinutes < 1) return 'now';
    if (since.inHours < 1) return '${since.inMinutes}m';
    if (since.inDays < 1) return '${since.inHours}h';
    if (since.inDays < 7) return '${since.inDays}d';
    return '${since.inDays ~/ 7}w';
  }

  PopupMenuItem<String> _menuItem(
    AppResponsive r,
    String value,
    IconData icon,
    String label, {
    bool danger = false,
  }) {
    final color = danger ? AppColors.error : AppColors.navy;
    return PopupMenuItem<String>(
      value: value,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final vendor = widget.slides.first.vendor;
    final product = widget.slides[_page].product;
    final category = (vendor.category ?? '').trim();
    final age = _age;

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
            padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(2), r.rw(12), r.rh(10)),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.brandOrange.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  child: ShopAvatar(
                    url:
                        ApiUrlResolver.resolve(vendor.imageUrl) ??
                        _debugPhoto('shop-${vendor.id}', size: 200),
                    size: r.rw(44),
                  ),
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
                      // What the shop is, then when it last posted.
                      if (category.isNotEmpty || age != null)
                        Text(
                          [
                            if (category.isNotEmpty) category,
                            ?age,
                          ].join('  •  '),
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
                SizedBox(width: r.rw(8)),
                if (widget.favorite)
                  PopupMenuButton<String>(
                    tooltip: 'More',
                    icon: const Icon(
                      LucideIcons.ellipsis,
                      color: AppColors.navy,
                    ),
                    padding: EdgeInsets.zero,
                    color: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    elevation: 8,
                    shadowColor: AppColors.navy.withValues(alpha: 0.25),
                    offset: const Offset(0, 36),
                    constraints: const BoxConstraints(
                      minWidth: 132,
                      maxWidth: 150,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    onSelected: (value) {
                      if (value == 'unfollow') widget.onFavorite();
                      if (value == 'visit') widget.onOpenShop();
                    },
                    itemBuilder: (_) => [
                      _menuItem(r, 'visit', LucideIcons.store, 'Visit shop'),
                      const PopupMenuItem<String>(
                        enabled: false,
                        height: 1,
                        padding: EdgeInsets.zero,
                        child: Divider(height: 1, color: AppColors.border),
                      ),
                      _menuItem(
                        r,
                        'unfollow',
                        LucideIcons.userMinus,
                        'Unfollow',
                        danger: true,
                      ),
                    ],
                  )
                else
                  _FollowButton(onTap: widget.onFavorite),
              ],
            ),
          ),
        ),
        // The next photo peeks in, so it is clear the post swipes.
        AspectRatio(
          aspectRatio: 1 / 0.92,
          child: PageView.builder(
            controller: _pages,
            padEnds: false,
            itemCount: widget.slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final slide = widget.slides[i].product;
              final image =
                  ApiUrlResolver.resolve(slide.imageUrl) ??
                  _debugPhoto(slide.id);
              final off = slide.discountPercent;
              return Padding(
                padding: EdgeInsets.only(
                  left: i == 0 ? r.rw(14) : r.rw(4),
                  right: i == widget.slides.length - 1 ? r.rw(14) : r.rw(4),
                ),
                child: GestureDetector(
                  onTap: () => widget.onOpenProduct(widget.slides[i]),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(r.rw(18)),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(r.rw(18)),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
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
                          if (off > 0)
                            Positioned(
                              left: r.rw(10),
                              top: r.rw(10),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: r.rw(9),
                                  vertical: r.rh(3),
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.brandOrange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$off% OFF',
                                  style: GoogleFonts.figtree(
                                    fontSize: r.sp(12),
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          // Name and price sit on the photo, on a soft fade.
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black54],
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  r.rw(12),
                                  r.rh(26),
                                  r.rw(12),
                                  r.rh(10),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        slide.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.figtree(
                                          fontSize: r.sp(15),
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: r.rw(8)),
                                    Text(
                                      _money(slide.priceMinor),
                                      style: GoogleFonts.figtree(
                                        fontSize: r.sp(16),
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(r.rw(6), r.rh(2), r.rw(14), 0),
          child: Row(
            children: [
              _LikeButton(hit: widget.slides[_page]),
              IconButton(
                tooltip: 'Share',
                onPressed: () => shareLink(
                  context,
                  message: _caption(product, vendor.name),
                  link: ShareLinks.product(product.id),
                  imageUrl: product.imageUrl,
                ),
                icon: Icon(
                  LucideIcons.share2,
                  size: r.sp(23),
                  color: AppColors.navy,
                ),
              ),
              const Spacer(),
              if (widget.slides.length > 1)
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
              const Spacer(),
              OutlinedButton(
                onPressed: widget.onOpenShop,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brandOrange,
                  side: const BorderSide(color: AppColors.brandOrange),
                  visualDensity: VisualDensity.compact,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Visit shop',
                  style: GoogleFonts.figtree(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Follows a shop, which is the same as saving it as a favourite. Once
/// followed, the post shows a menu instead.
class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Semantics(
      button: true,
      label: 'Follow shop',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(6),
          ),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Follow',
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Heart under a post: saves the product on show to the wishlist.
class _LikeButton extends ConsumerWidget {
  const _LikeButton({required this.hit});

  final SearchProductHit hit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final product = hit.product;
    final liked = ref.watch(
      profileProvider.select(
        (p) => p.wishlist.any((item) => item.productId == product.id),
      ),
    );
    return IconButton(
      tooltip: liked ? 'Remove from wishlist' : 'Add to wishlist',
      onPressed: () {
        final added = ref
            .read(profileProvider.notifier)
            .toggleWishlist(
              WishlistItem(
                id: 'wl-${product.id}',
                productId: product.id,
                name: product.name,
                storeName: hit.vendor.name,
                shopId: hit.vendor.id,
                price: product.priceMinor ~/ 100,
                mrp: product.mrpMinor ~/ 100,
                discountPercent: product.discountPercent,
                imageColor: AppColors.navySoft,
                placeholderIcon: LucideIcons.package,
                imageUrl: product.imageUrl,
              ),
            );
        if (added) showWishlistSavedToast(context);
      },
      icon: Icon(
        liked ? Icons.favorite_rounded : LucideIcons.heart,
        size: r.sp(25),
        color: liked ? AppColors.error : AppColors.navy,
      ),
    );
  }
}
