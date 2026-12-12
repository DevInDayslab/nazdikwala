import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/search_mock_data.dart';
import '../../data/search_models.dart';
import 'explore_feed_widgets.dart';
import 'search_premium_card.dart';

class ExploreGrid extends StatefulWidget {
  const ExploreGrid({
    super.key,
    required this.tiles,
    required this.selectedChip,
    required this.onChipSelected,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onRefresh,
    this.onTileTap,
    this.showViewMore = false,
    this.onViewMore,
    this.showChips = true,
    this.isFavorite,
    this.onFavoriteTap,
  });

  final List<ExploreTile> tiles;
  final ExploreChipId selectedChip;
  final ValueChanged<ExploreChipId> onChipSelected;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Future<void> Function()? onRefresh;
  final ValueChanged<ExploreTile>? onTileTap;
  final bool showViewMore;
  final VoidCallback? onViewMore;

  /// The Explore tab renders the chips as folder tabs above the search bar,
  /// so it hides this inline row.
  final bool showChips;

  /// Favourite state for shop cards; the heart is hidden without
  /// [onFavoriteTap].
  final bool Function(ExploreTile tile)? isFavorite;
  final ValueChanged<ExploreTile>? onFavoriteTap;

  @override
  State<ExploreGrid> createState() => _ExploreGridState();
}

class _ExploreGridState extends State<ExploreGrid> {
  final Set<ExploreFilter> _filters = {};

  void _toggle(ExploreFilter filter) {
    setState(() {
      if (!_filters.remove(filter)) _filters.add(filter);
    });
  }

  List<ExploreTile> get _visibleTiles => widget.tiles
      .where((tile) => _filters.every((filter) => filter.matches(tile)))
      .toList();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      children: [
        if (widget.showChips)
          _ExploreChips(
            selectedChip: widget.selectedChip,
            onChipSelected: widget.onChipSelected,
          ),
        Expanded(
          child: widget.isLoading
              ? const ExploreSkeletonList()
              : widget.errorMessage != null
              ? _ExploreError(
                  message: widget.errorMessage!,
                  onRetry: widget.onRetry,
                )
              : RefreshIndicator(
                  color: AppColors.navy,
                  onRefresh: widget.onRefresh ?? () async {},
                  child: widget.tiles.isEmpty
                      ? CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: const [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: _ExploreEmpty(),
                            ),
                          ],
                        )
                      : ListView(
                          key: const Key('explore-grid'),
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.only(
                            top: r.rh(4),
                            bottom:
                                r.rh(96) + MediaQuery.paddingOf(context).bottom,
                          ),
                          children: _sections(context),
                        ),
                ),
        ),
      ],
    );
  }

  List<Widget> _sections(BuildContext context) {
    final r = context.r;
    final tiles = _visibleTiles;
    final chip = widget.selectedChip;
    final copy = _ExploreTabCopy.of(chip);
    final shops = tiles
        .where((t) => t.kind != ExploreTileKind.product)
        .toList();
    final products = tiles
        .where((t) => t.kind == ExploreTileKind.product)
        .toList();
    final ranked = [...shops]
      ..sort((x, y) => (y.rating ?? 0).compareTo(x.rating ?? 0));

    Widget header(String title, ExploreChipId? seeAll) => ExploreSectionHeader(
      title: title,
      onSeeAll: seeAll == null || seeAll == chip
          ? null
          : () => widget.onChipSelected(seeAll),
    );

    List<Widget> rail(
      String title,
      List<ExploreTile> items, {
      ExploreChipId? seeAll,
    }) => items.length < 2
        ? const []
        : [
            header(title, seeAll),
            VGapPx(10),
            ExploreProductRail(products: items, onTap: widget.onTileTap),
            VGapPx(14),
          ];

    List<Widget> nearby() => _filters.isEmpty && shops.length >= 3
        ? [
            header(
              copy.nearbyTitle,
              chip == ExploreChipId.all ? ExploreChipId.shops : null,
            ),
            VGapPx(12),
            ExploreNewNearbyRow(
              shops: shops.take(8).toList(),
              onTap: widget.onTileTap,
            ),
            VGapPx(14),
          ]
        : const [];

    Widget shopCard(ExploreTile tile) => ExploreShopCard(
      key: Key('explore-tile-${tile.id}'),
      tile: tile,
      onTap: () => widget.onTileTap?.call(tile),
      isFavorite: widget.isFavorite?.call(tile) ?? tile.isFavorite,
      onFavoriteTap: widget.onFavoriteTap == null || tile.shopId == null
          ? null
          : () => widget.onFavoriteTap!(tile),
    );

    // Vertical featured cards, with horizontal rails slotted in after the
    // first and third card.
    List<Widget> interleave(List<ExploreTile> cards, List<List<Widget>> rails) {
      final out = <Widget>[];
      var next = 0;
      for (var i = 0; i < cards.length; i++) {
        out.add(shopCard(cards[i]));
        if ((i == 0 || i == 2) && next < rails.length) {
          out.addAll(rails[next++]);
        }
      }
      while (next < rails.length) {
        out.addAll(rails[next++]);
      }
      return out;
    }

    final List<Widget> body;
    switch (chip) {
      case ExploreChipId.products when products.isNotEmpty:
        final deals = products
            .where((t) => t.offer != null || t.originalPrice != null)
            .toList();
        body = [
          ...rail(copy.popularTitle, deals.length >= 2 ? deals : products),
          header(copy.moreTitle, null),
          VGapPx(10),
          ExploreProductGrid(products: products, onTap: widget.onTileTap),
          if (shops.isNotEmpty) ...[
            VGapPx(18),
            header('Shops with these products', ExploreChipId.shops),
            VGapPx(12),
            ...shops.take(3).map(shopCard),
          ],
        ];
      case ExploreChipId.all:
        body = [
          ...nearby(),
          ...interleave(shops, [
            rail(
              copy.popularTitle,
              (products.isNotEmpty ? products : ranked).take(10).toList(),
              seeAll: products.isNotEmpty
                  ? ExploreChipId.products
                  : ExploreChipId.shops,
            ),
            if (shops.length >= 3)
              rail(
                copy.moreTitle,
                (products.isNotEmpty ? ranked : shops.reversed.toList())
                    .take(10)
                    .toList(),
              ),
          ]),
          if (shops.isEmpty) ...rail(copy.popularTitle, products),
        ];
      case _:
        final lateNight = shops.where((t) => t.isLateNight).toList();
        body = [
          ...nearby(),
          ...interleave(shops, [
            rail(copy.popularTitle, ranked.take(10).toList()),
            if (chip == ExploreChipId.food && lateNight.length >= 2)
              rail('Open late tonight', lateNight)
            else if (shops.length >= 3)
              rail(copy.moreTitle, shops.reversed.take(10).toList()),
          ]),
          if (shops.isEmpty) ...rail(copy.popularTitle, products),
        ];
    }

    return [
      ExploreFilterPills(selected: _filters, onToggle: _toggle),
      VGapPx(18),
      if (tiles.isEmpty)
        SizedBox(height: r.rh(360), child: const _ExploreEmpty()),
      ...body,
      if (widget.showViewMore)
        Padding(
          padding: EdgeInsets.only(top: r.rh(4)),
          child: SearchPremiumCard(onUnlockPremium: widget.onViewMore),
        ),
    ];
  }
}

/// Section titles per Explore tab, so each tab reads as its own feed.
class _ExploreTabCopy {
  const _ExploreTabCopy(this.nearbyTitle, this.popularTitle, this.moreTitle);

  final String nearbyTitle;
  final String popularTitle;
  final String moreTitle;

  static _ExploreTabCopy of(ExploreChipId chip) => switch (chip) {
    ExploreChipId.all => const _ExploreTabCopy(
      'New nearby',
      'Popular near you',
      'More near you',
    ),
    ExploreChipId.shops => const _ExploreTabCopy(
      'New shops nearby',
      'Top rated shops',
      'More shops to explore',
    ),
    ExploreChipId.products => const _ExploreTabCopy(
      'New nearby',
      'Deals for you',
      'All products',
    ),
    ExploreChipId.food => const _ExploreTabCopy(
      'New places to eat',
      'Most loved restaurants',
      'More to eat nearby',
    ),
    ExploreChipId.services => const _ExploreTabCopy(
      'New professionals nearby',
      'Top rated services',
      'More services nearby',
    ),
  };
}

class _ExploreChips extends StatelessWidget {
  const _ExploreChips({
    required this.selectedChip,
    required this.onChipSelected,
  });

  final ExploreChipId selectedChip;
  final ValueChanged<ExploreChipId> onChipSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(44),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(6), r.rw(12), r.rh(8)),
        itemCount: SearchMockData.exploreChips.length,
        separatorBuilder: (context, index) => HGapPx(8),
        itemBuilder: (context, index) {
          final chip = SearchMockData.exploreChips[index];
          final selected = chip.id == selectedChip;
          return GestureDetector(
            onTap: () => onChipSelected(chip.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(7),
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.homeNavy : AppColors.surface,
                borderRadius: BorderRadius.circular(r.rw(20)),
                border: Border.all(
                  color: selected ? AppColors.homeNavy : AppColors.border,
                ),
              ),
              child: Text(
                chip.label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                  height: 1.1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ExploreSkeletonList extends StatelessWidget {
  const ExploreSkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ListView.builder(
      key: const Key('explore-skeleton'),
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: r.rh(12) + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: 4,
      itemBuilder: (context, index) => const _ExploreSkeletonCard(),
    );
  }
}

class _ExploreSkeletonCard extends StatefulWidget {
  const _ExploreSkeletonCard();

  @override
  State<_ExploreSkeletonCard> createState() => _ExploreSkeletonCardState();
}

class _ExploreSkeletonCardState extends State<_ExploreSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusXl);

    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          r.screenPadding.left,
          r.rh(6),
          r.screenPadding.right,
          r.rh(14),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.navySoft),
          ),
          child: Column(
            children: [
              Container(
                height: r.rh(170),
                decoration: BoxDecoration(
                  color: AppColors.navySoft,
                  borderRadius: BorderRadius.vertical(top: radius.topLeft),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(r.rw(12)),
                child: Row(
                  children: [
                    Container(
                      width: r.rw(46),
                      height: r.rw(46),
                      decoration: const BoxDecoration(
                        color: AppColors.navySoft,
                        shape: BoxShape.circle,
                      ),
                    ),
                    HGapPx(10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bar(r.rw(150), r.rh(12)),
                          VGapPx(8),
                          _bar(r.rw(96), r.rh(10)),
                        ],
                      ),
                    ),
                    Container(
                      width: r.rw(96),
                      height: r.rh(36),
                      decoration: BoxDecoration(
                        color: AppColors.navySoft,
                        borderRadius: BorderRadius.circular(r.rw(20)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.navySoft,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

class _ExploreEmpty extends StatelessWidget {
  const _ExploreEmpty();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.mapPinOff,
              size: r.sp(32),
              color: AppColors.textMuted,
            ),
            VGapPx(12),
            Text(
              'Nothing nearby in this category.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Try another filter or search for a shop or product.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreError extends StatelessWidget {
  const _ExploreError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.wifiOff, size: r.sp(32), color: AppColors.error),
            VGapPx(12),
            Text(
              'Couldn’t load nearby places',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
            if (onRetry != null) ...[
              VGapPx(16),
              TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}
