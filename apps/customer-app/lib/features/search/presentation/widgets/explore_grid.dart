import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_loader.dart';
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
    this.foodTiles = const [],
    this.serviceTiles = const [],
    this.productBuilder,
  });

  /// Draws a product with its cart control.
  final ExploreProductBuilder? productBuilder;

  /// Restaurants and service providers previewed on the All tab.
  final List<ExploreTile> foodTiles;
  final List<ExploreTile> serviceTiles;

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
    Widget header(String title, ExploreChipId? seeAll) => ExploreSectionHeader(
      title: title,
      onSeeAll: seeAll == null || seeAll == chip
          ? null
          : () => widget.onChipSelected(seeAll),
    );

    Widget shopCard(BuildContext context, ExploreTile tile, double width) =>
        ExploreShopCard(
          key: Key('explore-tile-${tile.id}'),
          width: width,
          tile: tile,
          onTap: () => widget.onTileTap?.call(tile),
          isFavorite: widget.isFavorite?.call(tile) ?? tile.isFavorite,
          onFavoriteTap: widget.onFavoriteTap == null || tile.shopId == null
              ? null
              : () => widget.onFavoriteTap!(tile),
        );

    Widget productCard(BuildContext context, ExploreTile tile, double width) =>
        KeyedSubtree(
          key: Key('explore-tile-${tile.id}'),
          child:
              widget.productBuilder?.call(context, tile, width) ??
              exploreProductTile(
                context,
                tile,
                width,
                onTap: () => widget.onTileTap?.call(tile),
              ),
        );

    ExploreCardBuilder cardFor(List<ExploreTile> items) =>
        items.first.kind == ExploreTileKind.product ? productCard : shopCard;

    List<Widget> rail(
      String title,
      List<ExploreTile> items, {
      ExploreChipId? seeAll,
    }) => items.isEmpty
        ? const []
        : [
            header(title, seeAll),
            VGapPx(10),
            ExploreRail(tiles: items.take(10).toList(), card: cardFor(items)),
            VGapPx(18),
          ];

    List<Widget> grid(String title, List<ExploreTile> items) => items.isEmpty
        ? const []
        : [
            header(title, null),
            VGapPx(10),
            ExploreCardGrid(tiles: items, card: cardFor(items)),
            VGapPx(18),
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

    List<ExploreTile> filtered(List<ExploreTile> items) => items
        .where((tile) => _filters.every((filter) => filter.matches(tile)))
        .toList();

    final body = <Widget>[
      ...switch (chip) {
        ExploreChipId.all => [
          ...nearby(),
          ...rail(
            'Products near you',
            products,
            seeAll: ExploreChipId.products,
          ),
          ...rail(
            'Food near you',
            filtered(widget.foodTiles),
            seeAll: ExploreChipId.food,
          ),
          ...rail(
            'Services near you',
            filtered(widget.serviceTiles),
            seeAll: ExploreChipId.services,
          ),
          ...grid('Shops near you', shops),
        ],
        ExploreChipId.shops => [...nearby(), ...grid('All shops', shops)],
        ExploreChipId.products => [
          ...grid(copy.moreTitle, products),
          ...grid('Shops with these products', shops.take(3).toList()),
        ],
        ExploreChipId.food => [
          ...grid('Restaurants', shops),
          ...grid('Popular dishes', products),
        ],
        ExploreChipId.services => grid('Services near you', shops),
      },
    ];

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
  const _ExploreTabCopy(this.nearbyTitle, this.moreTitle);

  final String nearbyTitle;
  final String moreTitle;

  static _ExploreTabCopy of(ExploreChipId chip) => switch (chip) {
    ExploreChipId.all => const _ExploreTabCopy('New nearby', 'More near you'),
    ExploreChipId.shops => const _ExploreTabCopy(
      'New shops nearby',
      'More shops to explore',
    ),
    ExploreChipId.products => const _ExploreTabCopy(
      'New nearby',
      'All products',
    ),
    ExploreChipId.food => const _ExploreTabCopy(
      'New places to eat',
      'More to eat nearby',
    ),
    ExploreChipId.services => const _ExploreTabCopy(
      'New professionals nearby',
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
  Widget build(BuildContext context) =>
      const AppLoader(key: Key('explore-skeleton'));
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
