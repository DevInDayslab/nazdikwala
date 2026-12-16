import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../ads/application/ad_provider.dart';
import '../../application/home_promos_provider.dart';
import '../../data/home_feed_models.dart';
import 'home_card_image.dart';

class HomeSponsoredBanner extends ConsumerStatefulWidget {
  const HomeSponsoredBanner({
    super.key,
    required this.banners,
    this.isLoading = false,
    this.promos = const [],
    required this.headerInset,
    required this.contentHeight,
    this.active = true,
    this.color,
    this.scrimHeight,
  });

  /// Admin-managed promos, shown when there are no paid [banners].
  final List<HomePromo> promos;

  /// Written with the current slide's colour, blended while swiping.
  final ValueNotifier<Color>? color;

  /// How far down the header is darkened; defaults to [headerInset].
  final double? scrimHeight;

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

  late final ValueNotifier<Color> _color =
      widget.color ?? ValueNotifier(AppColors.navy);

  /// Gloxal's own slides: the admin's, else the ones built into the app.
  static List<_HouseSlideData> _ownSlides(List<HomePromo> promos) =>
      promos.isEmpty
      ? _houseSlides
      : [
          for (final promo in promos)
            _HouseSlideData(
              imageUrl: promo.imageUrl,
              background: promo.background,
              label: promo.title,
              route: promo.link,
            ),
        ];

  /// Paid slides first (at most 3), then Gloxal's own up to 4 in all, with
  /// always at least one of ours.
  static const _maxPaid = 3;
  static const _slideTarget = 4;

  static List<HomeSponsoredBannerData> _paid(HomeSponsoredBanner banner) =>
      banner.banners.take(_maxPaid).toList();

  static List<_HouseSlideData> _house(HomeSponsoredBanner banner) {
    final own = _ownSlides(banner.promos);
    final paid = _paid(banner).length;
    return paid == 0 ? own : own.take(_slideTarget - paid).toList();
  }

  static int _countFor(HomeSponsoredBanner banner) =>
      _paid(banner).length + _house(banner).length;

  Color _slideColor(int page) {
    final paid = _paid(widget);
    final index = page % _slideCount;
    if (index < paid.length) return paid[index].designColor ?? AppColors.navy;
    return _house(widget)[index - paid.length].background;
  }

  void _updateColor() {
    if (!mounted || widget.isLoading) return;
    final at = _pageController.hasClients
        ? _pageController.page ?? _page.toDouble()
        : _page.toDouble();
    final from = at.floor();
    _color.value = Color.lerp(
      _slideColor(from),
      _slideColor(from + 1),
      at - from,
    )!;
  }

  int get _slideCount => _countFor(widget);

  bool get _loops => _slideCount > 1;

  @override
  void initState() {
    super.initState();
    _page = _loops ? _slideCount * (_loopMultiplier ~/ 2) : 0;
    _pageController = PageController(initialPage: _page)
      ..addListener(_updateColor);
    _startAutoPlay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateColor();
      _trackVisibleBanner(0);
    });
  }

  @override
  void didUpdateWidget(covariant HomeSponsoredBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _startAutoPlay();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateColor());
    if (_countFor(oldWidget) == _slideCount) return;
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
    if (widget.color == null) _color.dispose();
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
    final paid = _paid(widget);
    if (index < 0 || index >= paid.length) return;
    final adId = paid[index].adId;
    if (adId == null) return;
    unawaited(ref.read(adTrackingProvider).trackImpression(adId));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final banners = _paid(widget);
    // Gloxal's own promos follow the paid ones, so the slot is never empty.
    final ownSlides = _house(widget);
    final slideCount = _slideCount;
    final contentPadding = EdgeInsets.only(top: widget.headerInset);

    return SizedBox(
      // Full width even with no child (loading), whatever the parent allows.
      width: double.infinity,
      height: widget.headerInset + widget.contentHeight,
      child: ValueListenableBuilder<Color>(
        valueListenable: _color,
        builder: (context, color, child) =>
            ColoredBox(color: color, child: child),
        child: widget.isLoading
            ? Padding(
                padding:
                    contentPadding +
                    EdgeInsets.fromLTRB(r.rw(16), r.rw(12), r.rw(16), r.rw(16)),
                child: DecoratedBox(
                  key: const Key('hero-loading'),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(r.radiusLg),
                  ),
                ),
              )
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
                      if (index >= banners.length) {
                        return _HouseSlide(
                          data: ownSlides[index - banners.length],
                          contentPadding: contentPadding,
                        );
                      }
                      final banner = banners[index];
                      if (banner.designColor != null) {
                        return _DesignedSlide(
                          data: banner,
                          contentPadding: contentPadding,
                        );
                      }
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
                    height: widget.scrimHeight ?? widget.headerInset,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        key: const Key('hero-scrim'),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.black.withValues(alpha: 0.4),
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
          const ColoredBox(color: AppColors.navy),
          Padding(
            padding: contentPadding,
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
              ],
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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

/// A vendor's finished banner: the picture as approved, plus our own label.
class _DesignedSlide extends StatelessWidget {
  const _DesignedSlide({required this.data, required this.contentPadding});

  final HomeSponsoredBannerData data;
  final EdgeInsets contentPadding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Semantics(
      button: true,
      label: '${data.badgeLabel}. ${data.headline}',
      child: GestureDetector(
        onTap: data.onTap,
        child: ColoredBox(
          color: data.designColor!,
          child: Padding(
            padding: contentPadding,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AspectRatio(
                aspectRatio: 1170 / 480,
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    fit: StackFit.expand,
                    children: [
                      cachedRemoteImage(
                        context: context,
                        url: data.imageUrl!,
                        width: box.maxWidth,
                        height: box.maxHeight,
                        fit: BoxFit.contain,
                      ),
                      Positioned(
                        right: r.rw(8),
                        bottom: r.rw(8),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(8),
                            vertical: r.rw(2),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(r.radiusXl),
                          ),
                          child: Text(
                            data.badgeLabel,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(9),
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
          ),
        ),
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

/// A built-in slide is one artwork (PNG, WebP or animated GIF) with its text
/// drawn in, on a flat [background] that the hero continues behind the header.
/// Replace the file to change the slide.
class _HouseSlideData {
  const _HouseSlideData({
    this.art,
    this.imageUrl,
    required this.background,
    required this.label,
    required this.route,
  });

  /// A bundled asset, or [imageUrl] for one uploaded in the admin panel.
  final String? art;
  final String? imageUrl;
  final Color background;

  /// Read by screen readers in place of the text in the artwork.
  final String label;
  final String? route;
}

const _houseSlides = [
  _HouseSlideData(
    art: 'assets/images/home/hero/discover.png',
    background: Color(0xFFC2410C),
    label: 'Discover more around you. Explore nearby',
    route: AppRoutes.shopsNearYou,
  ),
  _HouseSlideData(
    art: 'assets/images/home/hero/late_night.png',
    background: Color(0xFF4C1D95),
    label: "Late night? We're open. See late deals",
    route: '${AppRoutes.shopsNearYou}?lateNight=true',
  ),
  _HouseSlideData(
    art: 'assets/images/home/hero/services.png',
    background: Color(0xFF0F766E),
    label: 'Services at your door. Find services',
    route: AppRoutes.shopsNearYou,
  ),
];

class _HouseSlide extends StatelessWidget {
  const _HouseSlide({required this.data, required this.contentPadding});

  final _HouseSlideData data;
  final EdgeInsets contentPadding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: data.label,
      child: GestureDetector(
        onTap: data.route == null ? null : () => context.push(data.route!),
        child: Padding(
          padding: contentPadding,
          child: ColoredBox(
            color: data.background,
            child: data.art != null
                ? Image.asset(
                    data.art!,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                  )
                : Align(
                    alignment: Alignment.bottomCenter,
                    child: LayoutBuilder(
                      // Uploaded art has the same shape as the bundled art.
                      builder: (context, box) => cachedRemoteImage(
                        context: context,
                        url: data.imageUrl!,
                        width: box.maxWidth,
                        height: box.maxWidth * 480 / 1170,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
