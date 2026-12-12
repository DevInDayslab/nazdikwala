import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_category_row.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../ads/application/ad_provider.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';

class HomeSponsoredBanner extends ConsumerStatefulWidget {
  const HomeSponsoredBanner({
    super.key,
    required this.banners,
    this.isLoading = false,
    required this.headerInset,
    required this.contentHeight,
    this.active = true,
  });

  /// False while hidden: no auto-play, so no impressions are counted.
  final bool active;

  /// Room above the slide content, where the header and tabs sit.
  final double headerInset;

  /// Height of the slide's own content.
  final double contentHeight;

  final List<HomeSponsoredBannerData> banners;
  final bool isLoading;

  @override
  ConsumerState<HomeSponsoredBanner> createState() =>
      _HomeSponsoredBannerState();
}

class _HomeSponsoredBannerState extends ConsumerState<HomeSponsoredBanner> {
  static const _autoPlayInterval = Duration(seconds: 4);
  static const _animDuration = Duration(milliseconds: 450);

  /// Virtual pages per real slide set, so the carousel can always move
  /// forward and wrap from the last slide straight into the first.
  static const _loopMultiplier = 10000;

  late final PageController _pageController;
  Timer? _autoPlayTimer;
  int _index = 0;
  int _page = 0;

  int get _slideCount =>
      widget.banners.isEmpty ? _houseSlides.length : widget.banners.length;

  bool get _loops => _slideCount > 1;

  @override
  void initState() {
    super.initState();
    _page = _loops ? _slideCount * (_loopMultiplier ~/ 2) : 0;
    _pageController = PageController(initialPage: _page);
    _startAutoPlay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackVisibleBanner(0);
    });
  }

  @override
  void didUpdateWidget(covariant HomeSponsoredBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _startAutoPlay();
    final oldCount = oldWidget.banners.isEmpty
        ? _houseSlides.length
        : oldWidget.banners.length;
    if (oldCount == _slideCount) return;
    _index = 0;
    _page = _loops ? _slideCount * (_loopMultiplier ~/ 2) : 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(_page);
      }
    });
    _startAutoPlay();
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    if (!_loops || !widget.active) return;

    _autoPlayTimer = Timer.periodic(_autoPlayInterval, (_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.animateToPage(
        _page + 1,
        duration: _animDuration,
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _onPageChanged(int page) {
    final index = page % _slideCount;
    setState(() {
      _page = page;
      _index = index;
    });
    _trackVisibleBanner(index);
    _startAutoPlay();
  }

  void _trackVisibleBanner(int index) {
    if (index < 0 || index >= widget.banners.length) return;
    final adId = widget.banners[index].adId;
    if (adId == null) return;
    unawaited(ref.read(adTrackingProvider).trackImpression(adId));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final banners = widget.banners;
    // No paid ads for this area: show Gloxal's own promos instead so the
    // carousel slot is never empty.
    final slideCount = banners.isEmpty ? _houseSlides.length : banners.length;
    final contentPadding = EdgeInsets.only(top: widget.headerInset);

    return SizedBox(
      height: widget.headerInset + widget.contentHeight,
      child: ColoredBox(
        color: AppColors.navy,
        child: widget.isLoading
            ? null
            : Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: slideCount > 1
                        ? slideCount * _loopMultiplier
                        : slideCount,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, page) {
                      final index = page % slideCount;
                      if (banners.isEmpty) {
                        return _HouseSlide(
                          data: _houseSlides[index],
                          contentPadding: contentPadding,
                        );
                      }
                      final banner = banners[index];
                      return _SponsoredBannerSlide(
                        data: banner,
                        onTap: banner.onTap,
                        contentPadding: contentPadding,
                      );
                    },
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: widget.headerInset,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        key: const Key('hero-scrim'),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.black.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (slideCount > 1)
                    Positioned(
                      bottom: r.rw(8),
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < slideCount; i++) ...[
                            if (i > 0) HGapPx(5),
                            _Dot(active: i == _index, r: r),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _SponsoredBannerSlide extends StatelessWidget {
  const _SponsoredBannerSlide({
    required this.data,
    required this.contentPadding,
    this.onTap,
  });

  final EdgeInsets contentPadding;

  final HomeSponsoredBannerData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final hasImage = data.imageUrl != null && data.imageUrl!.trim().isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            cachedRemoteImage(
              context: context,
              url: data.imageUrl!,
              width: MediaQuery.sizeOf(context).width,
              height: MediaQuery.sizeOf(context).width,
              error: const ColoredBox(color: AppColors.navy),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: hasImage
                    ? [
                        Colors.black.withValues(alpha: 0.28),
                        Colors.black.withValues(alpha: 0.72),
                      ]
                    : [data.backgroundStart, data.backgroundEnd],
              ),
            ),
          ),
          Padding(
            padding:
                contentPadding +
                EdgeInsets.fromLTRB(r.rw(16), r.rw(8), r.rw(16), r.rw(22)),
            // Scales down rather than overflowing when a slide carries every
            // optional line.
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: box.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: r.rw(10),
                              vertical: r.rh(4),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(r.radiusXl),
                            ),
                            child: Text(
                              data.badgeLabel,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(10),
                                fontWeight: FontWeight.w800,
                                color: data.backgroundStart,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (data.etaLabel != null)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.rw(8),
                                vertical: r.rh(4),
                              ),
                              decoration: BoxDecoration(
                                color: data.accentColor,
                                borderRadius: BorderRadius.circular(r.radiusSm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.clock,
                                    size: r.sp(10),
                                    color: Colors.white,
                                  ),
                                  HGapPx(4),
                                  Text(
                                    data.etaLabel!,
                                    style: GoogleFonts.figtree(
                                      fontSize: r.sp(9),
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      VGapPx(8),
                      Text(
                        data.headline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(17),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.25,
                        ),
                      ),
                      if (data.subtitle != null) ...[
                        VGapPx(6),
                        Text(
                          data.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                      if (data.ctaLabel != null && data.promoCode != null) ...[
                        VGapPx(12),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(12),
                            vertical: r.rh(8),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(r.radiusMd),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${data.ctaLabel!}: ',
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(11),
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              Text(
                                data.promoCode!,
                                style: GoogleFonts.figtree(
                                  fontSize: r.sp(12),
                                  fontWeight: FontWeight.w800,
                                  color: data.accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.active, required this.r});

  final bool active;
  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: active ? r.rw(16) : r.rw(6),
      height: r.rw(6),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.white38,
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
    );
  }
}

class _HouseSlideData {
  const _HouseSlideData({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.asset,
    required this.route,
    required this.colors,
  });

  final String title;
  final String subtitle;
  final String cta;
  final String asset;
  final String route;
  final List<Color> colors;
}

const _houseSlides = [
  _HouseSlideData(
    title: 'Discover more.\nRight around you.',
    subtitle: 'Local finds. Global possibilities.',
    cta: 'Explore nearby',
    asset: 'assets/images/home/near_you_illustration.png',
    route: AppRoutes.shopsNearYou,
    colors: [Color(0xFF12184A), Color(0xFF2D3480)],
  ),
  _HouseSlideData(
    title: 'Late night?\nWe are still open.',
    subtitle: 'Shops serving after 10 PM near you.',
    cta: 'See late deals',
    asset: HomeCategoryAssets.food,
    route: '${AppRoutes.shopsNearYou}?lateNight=true',
    colors: [Color(0xFF3B1F4E), Color(0xFF12184A)],
  ),
  _HouseSlideData(
    title: 'Services at\nyour doorstep.',
    subtitle: 'Repairs, salons, tutors and more.',
    cta: 'Find services',
    asset: HomeCategoryAssets.services,
    route: AppRoutes.shopsNearYou,
    colors: [Color(0xFF0F4C5C), Color(0xFF12184A)],
  ),
];

class _HouseSlide extends StatelessWidget {
  const _HouseSlide({required this.data, required this.contentPadding});

  final _HouseSlideData data;
  final EdgeInsets contentPadding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final art = r.rw(118);
    return GestureDetector(
      onTap: () => context.push(data.route),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: data.colors,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: r.rw(10),
              bottom: r.rw(14),
              child: Image.asset(
                data.asset,
                width: art,
                height: art,
                fit: BoxFit.contain,
                cacheWidth: cachePx(art, dpr),
              ),
            ),
            Padding(
              padding:
                  contentPadding +
                  EdgeInsets.fromLTRB(r.rw(16), r.rw(10), art, r.rw(22)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    maxLines: 2,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(19),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                      letterSpacing: -0.4,
                    ),
                  ),
                  VGapPx(4),
                  Text(
                    data.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(14),
                      vertical: r.rw(8),
                    ),
                    decoration: const ShapeDecoration(
                      color: Colors.white,
                      shape: StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          data.cta,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        HGapPx(6),
                        Icon(
                          LucideIcons.arrowRight,
                          size: r.sp(14),
                          color: AppColors.navy,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
