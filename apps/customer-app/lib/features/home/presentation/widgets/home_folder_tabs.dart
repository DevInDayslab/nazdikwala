import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fit_or_scroll.dart';
import 'home_card_image.dart';

class HomeFolderTab {
  const HomeFolderTab({
    required this.label,
    this.imageAsset,
    this.icon,
    this.onTap,
  }) : assert(imageAsset != null || icon != null);

  final String label;
  final String? imageAsset;
  final IconData? icon;
  final VoidCallback? onTap;
}

/// Folder tabs: slanted, rounded tabs whose selected tab flares into the
/// navy panel below as one seamless shape. The selection glides between tabs
/// and the row scrolls to keep it in view. The panel hosts [child] (usually
/// the search bar).
class HomeFolderTabsPanel extends StatefulWidget {
  const HomeFolderTabsPanel({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.child,
    this.onHero = false,
    this.heroColor,
    this.minTabWidth,
  });

  /// Over hero artwork: pictures above names, no panel of its own. The
  /// selected tab takes [heroColor] so it runs into the area below.
  final bool onHero;
  final ValueListenable<Color>? heroColor;

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final Widget child;

  /// Narrowest a tab may get before the row scrolls.
  final double? minTabWidth;

  static const tabHeight = 72.0;
  static const heroTabHeight = 76.0;
  static const _minHeroTabWidth = 104.0;
  static const _minTabWidth = 104.0;
  static const _panelRadius = 22.0;
  static const _imageSize = 30.0;

  /// How far a tab's side leans from foot to top. The selected one leans more.
  static const _slant = 8.0;
  static const _activeSlant = 13.0;
  static const _corner = 16.0;
  static const _flare = 16.0;

  /// Room left beside the first and last tab.
  static const _leading = 2.0;
  static const _trailing = 8.0;

  @override
  State<HomeFolderTabsPanel> createState() => _HomeFolderTabsPanelState();
}

class _HomeFolderTabsPanelState extends State<HomeFolderTabsPanel>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 220);

  late final AnimationController _position;
  final _scroll = ScrollController();
  double _tabWidth = 0;
  double _viewport = 0;

  @override
  void initState() {
    super.initState();
    // Created here, not lazily: an offstage panel may never lay out, and
    // creating a ticker from dispose() is an error.
    _position = AnimationController.unbounded(
      vsync: this,
      value: widget.selectedIndex.toDouble(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the tab pictures up front so switching never pops them in.
    final width = cachePx(
      context.r.rw(HomeFolderTabsPanel._imageSize),
      MediaQuery.devicePixelRatioOf(context),
    );
    for (final tab in widget.tabs) {
      final asset = tab.imageAsset;
      if (asset == null) continue;
      precacheImage(
        ResizeImage.resizeIfNeeded(width, null, AssetImage(asset)),
        context,
        onError: (_, _) {},
      );
    }
  }

  @override
  void didUpdateWidget(covariant HomeFolderTabsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;
    _position.animateTo(
      widget.selectedIndex.toDouble(),
      duration: _duration,
      curve: Curves.easeOutCubic,
    );
    _centreSelected();
  }

  void _centreSelected() {
    if (!_scroll.hasClients) return;
    final target =
        context.r.rw(HomeFolderTabsPanel._leading) +
        (widget.selectedIndex + 0.5) * _tabWidth -
        _viewport / 2;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: _duration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _position.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final onHero = widget.onHero;
    final height = r.rw(
      onHero
          ? HomeFolderTabsPanel.heroTabHeight
          : HomeFolderTabsPanel.tabHeight,
    );
    final slant = r.rw(HomeFolderTabsPanel._slant);
    // Over the hero the row starts flush, showing half of a fourth tab.
    final leading = onHero ? 0.0 : r.rw(HomeFolderTabsPanel._leading);
    final trailing = onHero ? 0.0 : r.rw(HomeFolderTabsPanel._trailing);
    final tabs = widget.tabs;
    final selected = widget.selectedIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.maxWidth;
        _tabWidth = fitOrScrollItemWidth(
          available: _viewport - leading - trailing,
          count: tabs.length,
          minItemWidth: r.rw(
            widget.minTabWidth ??
                (onHero
                    ? HomeFolderTabsPanel._minHeroTabWidth
                    : HomeFolderTabsPanel._minTabWidth),
          ),
        );
        final total = leading + _tabWidth * tabs.length + trailing;
        final radius = Radius.circular(r.rw(HomeFolderTabsPanel._panelRadius));

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: height,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                child: SizedBox(
                  width: total,
                  height: height,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: FolderTabsPainter(
                        count: tabs.length,
                        position: _position,
                        slant: slant,
                        activeSlant: r.rw(HomeFolderTabsPanel._activeSlant),
                        topRadius: r.rw(HomeFolderTabsPanel._corner),
                        flare: r.rw(HomeFolderTabsPanel._flare),
                        leading: leading,
                        trailing: trailing,
                        onHero: onHero,
                        activeColor: widget.heroColor,
                      ),
                      child: Row(
                        children: [
                          SizedBox(width: leading),
                          for (var i = 0; i < tabs.length; i++)
                            SizedBox(
                              key: Key('folder-tab-$i'),
                              width: _tabWidth,
                              child: _FolderTabContent(
                                tab: tabs[i],
                                selected: i == selected,
                                topInset: 0,
                                onHero: onHero,
                                sideInset: slant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (onHero)
              Padding(
                padding: EdgeInsets.symmetric(vertical: r.rw(8)),
                child: widget.child,
              )
            else
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(0, r.rw(12), 0, r.rw(12)),
                decoration: BoxDecoration(
                  color: AppColors.headerPanel,
                  borderRadius: BorderRadius.vertical(bottom: radius),
                ),
                child: widget.child,
              ),
          ],
        );
      },
    );
  }
}

/// Repaints from [position] (a fractional tab index) without rebuilding.
class FolderTabsPainter extends CustomPainter {
  FolderTabsPainter({
    required this.count,
    required this.position,
    required this.slant,
    required this.activeSlant,
    required this.topRadius,
    required this.flare,
    this.leading = 0,
    this.trailing = 0,
    this.onHero = false,
    this.activeColor,
  }) : super(repaint: Listenable.merge([position, activeColor]));

  final bool onHero;
  final ValueListenable<Color>? activeColor;

  final int count;
  final Animation<double> position;
  final double slant;
  final double activeSlant;
  final double topRadius;
  final double flare;
  final double leading;
  final double trailing;

  /// One tab. Its sides lean around the line it shares with its neighbour,
  /// so tabs touch with no gap. The selected one flares into the panel.
  Path _tab(Size size, double at, {required bool active}) {
    final w = (size.width - leading - trailing) / count;
    final x0 = leading + w * at;
    final x1 = x0 + w;
    // Just above the panel, so the line along the foot stays visible.
    final h = size.height - 0.6;
    final s = active ? activeSlant : slant;
    final f = active ? flare : 0.0;
    final t = topRadius;
    final footLeft = x0 - s / 2;
    final footRight = x1 + s / 2;
    final topLeft = x0 + s / 2;
    final topRight = x1 - s / 2;

    final path = Path()..moveTo(footLeft - f, h);
    if (active) {
      path.quadraticBezierTo(footLeft, h, footLeft + s * f / h, h - f);
    }
    path
      ..lineTo(topLeft - s * t / h, t)
      ..quadraticBezierTo(topLeft, 0, topLeft + t, 0)
      ..lineTo(topRight - t, 0)
      ..quadraticBezierTo(topRight, 0, topRight + s * t / h, t);
    if (active) {
      path
        ..lineTo(footRight - s * f / h, h - f)
        ..quadraticBezierTo(footRight, h, footRight + f, h)
        // Down into the panel, out of the rim's reach.
        ..lineTo(footRight + f, h + 3)
        ..lineTo(footLeft - f, h + 3);
    } else {
      path.lineTo(footRight, h);
    }
    return path..close();
  }

  /// White light falling from the top of [bounds], strongest first.
  static Shader _fade(Rect bounds, double top, double bottom) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.white.withValues(alpha: top),
      Colors.white.withValues(alpha: bottom),
    ],
  ).createShader(bounds);

  /// A card's border: all but gone on its left side, clear on the right.
  static Shader _rim(
    Rect bounds,
    double left,
    double right, {
    double hold = 0.15,
  }) => LinearGradient(
    colors: [
      Colors.white.withValues(alpha: left),
      Colors.white.withValues(alpha: right),
    ],
    // Hold the left edge, slant and corner included, at its faintest.
    stops: [hold, 1],
  ).createShader(bounds);

  @override
  void paint(Canvas canvas, Size size) {
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    Path? before;
    for (var i = 0; i < count; i++) {
      final whole = _tab(size, i.toDouble(), active: false);
      final bounds = whole.getBounds();
      // A tab tucks its foot behind the one to its left.
      final path = before == null
          ? whole
          : Path.combine(PathOperation.difference, whole, before);
      before = whole;
      // The selected tab is drawn once, on top; its resting shape would
      // peek out beside it.
      if ((i - position.value).abs() < 0.05) continue;
      canvas
        ..drawPath(path, Paint()..shader = _fade(bounds, 0.09, 0.02))
        ..save()
        ..clipRect(Rect.fromLTRB(-40, -40, size.width + 40, size.height - 1.3))
        ..drawPath(path, rim..shader = _rim(bounds, 0, 0.3))
        ..restore();
    }

    final active = _tab(size, position.value, active: true);
    final bounds = active.getBounds();
    final base = activeColor?.value ?? AppColors.headerPanel;
    // Nothing above the tabs' foot may spill into the panel below.
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-40, -40, size.width + 40, size.height))
      ..drawPath(
        active.shift(const Offset(0, -1)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..restore();
    canvas
      ..drawPath(active, Paint()..color = base)
      ..drawPath(active, Paint()..shader = _fade(bounds, 0.08, 0))
      // A lamp just above the picture.
      ..save()
      ..clipPath(active);
    final lamp = Rect.fromCircle(
      center: Offset(bounds.center.dx, bounds.top),
      radius: size.width / count * 0.55,
    );
    canvas
      ..drawRect(
        lamp,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.26),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(lamp),
      )
      ..restore()
      ..save()
      // No rim under the foot, so tab and panel stay one shape.
      ..clipRect(Rect.fromLTRB(-40, -40, size.width + 40, size.height))
      ..drawPath(active, rim..shader = _rim(bounds, 0.14, 0.45))
      ..restore();
    _footLine(canvas, size, rim);
  }

  /// The line along the foot of the tabs, right across the header. It leaves
  /// the selected tab's curves at their own strength and fades outwards.
  void _footLine(Canvas canvas, Size size, Paint rim) {
    final w = (size.width - leading - trailing) / count;
    final reach = activeSlant / 2 + flare;
    final left = leading + w * position.value - reach;
    final right = leading + w * (position.value + 1) + reach;
    final y = size.height - 0.6;

    void line(double from, double to, double fromAlpha, double toAlpha) {
      if (to <= from) return;
      canvas.drawLine(
        Offset(from, y),
        Offset(to, y),
        rim
          ..shader = _rim(
            Rect.fromLTRB(from, y - 1, to, y + 1),
            fromAlpha,
            toAlpha,
            hold: 0,
          ),
      );
    }

    line(-40, left, 0, 0.14);
    line(right, size.width + 40, 0.45, 0.12);
  }

  @override
  bool shouldRepaint(FolderTabsPainter old) =>
      old.count != count ||
      old.slant != slant ||
      old.activeSlant != activeSlant ||
      old.leading != leading ||
      old.flare != flare ||
      old.onHero != onHero ||
      old.activeColor != activeColor;
}

class _FolderTabContent extends StatelessWidget {
  const _FolderTabContent({
    required this.tab,
    required this.selected,
    required this.topInset,
    required this.sideInset,
    this.onHero = false,
  });

  final bool onHero;

  final HomeFolderTab tab;
  final bool selected;
  final double topInset;
  final double sideInset;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    const textColor = Colors.white;
    final size = r.rw(HomeFolderTabsPanel._imageSize);
    final picture = SizedBox.square(
      dimension: size,
      child: tab.imageAsset == null
          ? Icon(tab.icon, size: size * 0.68, color: textColor)
          : Image.asset(
              tab.imageAsset!,
              fit: BoxFit.contain,
              cacheWidth: cachePx(size, MediaQuery.devicePixelRatioOf(context)),
              filterQuality: FilterQuality.medium,
            ),
    );
    final name = tab.label.contains('/')
        ? tab.label
        : tab.label.replaceFirst(' & ', ' &\n');

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tab.onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            sideInset,
            topInset + r.rw(8),
            sideInset,
            r.rw(6),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                picture,
                const VGapPx(4),
                Text(
                  name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: AppText.caption(context, color: textColor).copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    height: 1.15,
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
