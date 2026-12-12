import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../home/presentation/widgets/home_category_row.dart';
import '../../../home/presentation/widgets/home_folder_tabs.dart';
import '../../data/categories_models.dart';

/// Folder tab for a categories section, sharing Home's tab artwork.
HomeFolderTab categoriesFolderTabFor(
  CategoryChipData chip, {
  VoidCallback? onTap,
}) {
  final visual = _visualFor(chip.sectionId);
  return HomeFolderTab(
    label: chip.label,
    imageAsset: visual.asset,
    onTap: onTap,
  );
}

({IconData icon, Color color, Color background, String asset}) _visualFor(
  String sectionId,
) {
  switch (sectionId) {
    case 'shop':
      return (
        icon: LucideIcons.store,
        color: AppColors.categoryShop,
        background: AppColors.categoryShopBg,
        asset: HomeCategoryAssets.shop,
      );
    case 'services':
      return (
        icon: LucideIcons.wrench,
        color: AppColors.categoryServices,
        background: AppColors.categoryServicesBg,
        asset: HomeCategoryAssets.services,
      );
    case 'food':
      return (
        icon: LucideIcons.utensils,
        color: AppColors.categoryFood,
        background: AppColors.categoryFoodBg,
        asset: HomeCategoryAssets.food,
      );
    case 'jobs':
      return (
        icon: LucideIcons.briefcase,
        color: AppColors.categoryJobs,
        background: AppColors.categoryJobsBg,
        asset: HomeCategoryAssets.jobs,
      );
    case 'all':
      return (
        icon: LucideIcons.layoutGrid,
        color: AppColors.textSecondary,
        background: AppColors.background,
        asset: HomeCategoryAssets.more,
      );
    case 'lifestyle':
      return (
        icon: LucideIcons.ticket,
        color: AppColors.categoryFun,
        background: AppColors.categoryFunBg,
        asset: HomeCategoryAssets.fun,
      );
    case 'experiences':
      return (
        icon: LucideIcons.building2,
        color: AppColors.categoryStay,
        background: AppColors.categoryStayBg,
        asset: HomeCategoryAssets.stay,
      );
    default:
      return (
        icon: LucideIcons.layoutGrid,
        color: AppColors.textSecondary,
        background: AppColors.background,
        asset: HomeCategoryAssets.more,
      );
  }
}

class CategoriesSearchBar extends StatefulWidget {
  const CategoriesSearchBar({super.key, this.onTap, this.onCameraTap});

  final VoidCallback? onTap;
  final VoidCallback? onCameraTap;

  @override
  State<CategoriesSearchBar> createState() => _CategoriesSearchBarState();
}

class _CategoriesSearchBarState extends State<CategoriesSearchBar> {
  static const _placeholders = [
    'Search shops, food, jobs...',
    'Search Products',
    'Search Services',
    'Search nearby stores...',
  ];

  static const _cycleDuration = Duration(seconds: 2);
  static const _animationDuration = Duration(milliseconds: 350);

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_cycleDuration, (_) {
      if (!mounted) return;
      setState(() {
        _index = (_index + 1) % _placeholders.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final placeholderStyle = GoogleFonts.figtree(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(r.rw(28)),
          child: Ink(
            padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(2), r.rw(6), r.rh(2)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.rw(28)),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: r.rw(8),
                  offset: Offset(0, r.rh(1)),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.search,
                  size: r.iconMd,
                  color: AppColors.textMuted,
                ),
                HGapPx(10),
                Expanded(
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: _animationDuration,
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: Alignment.centerLeft,
                          children: <Widget>[
                            ...previousChildren,
                            ?currentChild,
                          ],
                        );
                      },
                      transitionBuilder: (child, animation) {
                        final offset = Tween<Offset>(
                          begin: const Offset(0, 0.7),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: offset,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        _placeholders[_index],
                        key: ValueKey(_index),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: placeholderStyle,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  key: const Key('categories-search-mic'),
                  onTap: () => ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('Voice search is coming soon'),
                      ),
                    ),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox.square(
                    dimension: r.rw(36),
                    child: Icon(
                      LucideIcons.mic,
                      size: r.sp(18),
                      color: AppColors.navy,
                    ),
                  ),
                ),
                Container(width: 1, height: r.rw(22), color: AppColors.border),
                GestureDetector(
                  onTap: widget.onCameraTap,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: r.rw(36),
                    height: r.rw(36),
                    child: Icon(
                      LucideIcons.camera,
                      size: r.sp(18),
                      color: AppColors.navy,
                    ),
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

class CategoriesSectionTitle extends StatelessWidget {
  const CategoriesSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(20), r.rw(16), r.rh(12)),
      child: Text(title, style: AppText.headline(context)),
    );
  }
}

/// Four-across grid of picture tiles with the name underneath.
class CategoriesTileRow extends StatelessWidget {
  const CategoriesTileRow({
    super.key,
    required this.items,
    required this.onTap,
  });

  final List<CategoryTileData> items;
  final ValueChanged<CategoryTileData> onTap;

  static const _columns = 4;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final r = context.r;
    final gap = r.rw(10);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Floored so rounding never pushes the fourth tile to a new row.
          final tileWidth =
              ((constraints.maxWidth - gap * (_columns - 1)) / _columns)
                  .floorToDouble();
          return Wrap(
            spacing: gap,
            runSpacing: r.rh(14),
            children: [
              for (final item in items)
                SizedBox(
                  width: tileWidth,
                  child: CategoryGridTile(item: item, onTap: () => onTap(item)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class CategoryGridTile extends StatelessWidget {
  const CategoryGridTile({super.key, required this.item, this.onTap});

  final CategoryTileData item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(16));

    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: radius,
                child: ColoredBox(
                  color: AppColors.tile,
                  // Slight zoom trims the rounded edges baked into some art.
                  child: Transform.scale(
                    scale: 1.06,
                    child: _CategoryFillImage(
                      imageUrl: item.imageUrl,
                      imageColor: item.backgroundColor,
                      placeholderIcon: item.placeholderIcon,
                      borderRadius: 0,
                    ),
                  ),
                ),
              ),
            ),
            VGapPx(6),
            Text(
              item.label,
              // Three, so long names like "AC & Appliance Repair" stay whole.
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.caption(context, color: AppColors.navy),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shop card: profile picture, who it is and a way in.
class CategorySpotlightCard extends StatelessWidget {
  const CategorySpotlightCard({super.key, required this.store, this.onTap});

  final CategorySpotlightStore store;
  final VoidCallback? onTap;

  static const avatarSize = 46.0;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatar = r.rw(avatarSize);
    final radius = BorderRadius.circular(r.rw(18));
    final rating = store.rating ?? 0;
    final offer = store.offer?.trim() ?? '';
    final category = store.category?.trim() ?? '';
    final muted = AppText.caption(context, color: AppColors.textMuted);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x14121845),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(r.rw(12)),
              child: Row(
                children: [
                  Container(
                    width: avatar,
                    height: avatar,
                    padding: EdgeInsets.all(r.rw(4)),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: store.imageUrl?.trim().isNotEmpty ?? false
                        ? _CategoryFillImage(
                            imageUrl: store.imageUrl,
                            imageColor: AppColors.surface,
                            placeholderIcon: store.placeholderIcon,
                            borderRadius: avatar,
                          )
                        : Image.asset('assets/images/home/chat_shopfront.png'),
                  ),
                  HGapPx(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title(context),
                        ),
                        Text(
                          [
                            category.isEmpty ? 'Local shop' : category,
                            if (offer.isNotEmpty) offer,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        ),
                        VGapPx(2),
                        Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: '★ ',
                                style: TextStyle(color: Color(0xFFF59E0B)),
                              ),
                              TextSpan(
                                text: rating > 0
                                    ? rating.toStringAsFixed(1)
                                    : 'New',
                              ),
                              if (store.distance != null)
                                TextSpan(text: '  ·  ${store.distance}'),
                              if (store.isOpen != null)
                                TextSpan(
                                  text: store.isOpen!
                                      ? '  ·  Open'
                                      : '  ·  Closed',
                                  style: TextStyle(
                                    color: store.isOpen!
                                        ? AppColors.success
                                        : AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption(
                            context,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HGapPx(8),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(14),
                      vertical: r.rh(8),
                    ),
                    decoration: const ShapeDecoration(
                      color: AppColors.navy,
                      shape: StadiumBorder(),
                    ),
                    child: Text(
                      'View store',
                      style: AppText.caption(context, color: Colors.white),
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

/// One shop at a time, moving on by itself, with page dots.
class CategoriesSpotlightRow extends StatefulWidget {
  const CategoriesSpotlightRow({
    super.key,
    required this.stores,
    required this.onTap,
  });

  final List<CategorySpotlightStore> stores;
  final ValueChanged<CategorySpotlightStore> onTap;

  @override
  State<CategoriesSpotlightRow> createState() => _CategoriesSpotlightRowState();
}

class _CategoriesSpotlightRowState extends State<CategoriesSpotlightRow> {
  final _controller = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  /// Restarted on every page change, so a swipe gets the full pause too.
  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_controller.hasClients || widget.stores.length < 2) {
        return;
      }
      // Stay put on a hidden tab or when the phone asks for less motion.
      if (!TickerMode.getValuesNotifier(context).value.enabled ||
          MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      _controller.animateToPage(
        (_page + 1) % widget.stores.length,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stores = widget.stores;
    if (stores.isEmpty) {
      return const SizedBox.shrink();
    }

    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    // The round picture or three lines of text, plus padding.
    final avatar = r.rw(CategorySpotlightCard.avatarSize);
    final text =
        (scaler.scale(r.sp(15)) + scaler.scale(r.sp(12)) * 2) * 1.35 + r.rh(2);
    final height = (text > avatar ? text : avatar) + r.rw(24) + r.rh(22);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: _controller,
            itemCount: stores.length,
            onPageChanged: (page) {
              setState(() => _page = page);
              _restartTimer();
            },
            itemBuilder: (context, index) {
              final store = stores[index];
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(5),
                  r.rh(2),
                  r.rw(5),
                  r.rh(12),
                ),
                child: CategorySpotlightCard(
                  store: store,
                  onTap: () => widget.onTap(store),
                ),
              );
            },
          ),
        ),
        if (stores.length > 1) ...[
          VGapPx(8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < stores.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.symmetric(horizontal: r.rw(3)),
                  width: r.rw(i == _page ? 16 : 6),
                  height: r.rw(6),
                  decoration: BoxDecoration(
                    color: i == _page
                        ? AppColors.brandOrange
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(r.rw(3)),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Pulsing browse layout while shop/service discovery loads (API mode).
class CategoriesBrowseSkeleton extends StatelessWidget {
  const CategoriesBrowseSkeleton({super.key});

  @override
  Widget build(BuildContext context) =>
      const AppLoader(key: Key('categories-browse-skeleton'));
}

class _CategoryFillImage extends StatelessWidget {
  const _CategoryFillImage({
    required this.imageColor,
    required this.placeholderIcon,
    required this.borderRadius,
    this.imageUrl,
  });

  final Color imageColor;
  final IconData placeholderIcon;
  final double borderRadius;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return HomeCardImage(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          imageColor: imageColor,
          placeholderIcon: placeholderIcon,
          imageUrl: imageUrl,
          borderRadius: BorderRadius.circular(borderRadius),
        );
      },
    );
  }
}
