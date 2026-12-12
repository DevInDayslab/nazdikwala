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
    final target = (widget.selectedIndex + 0.5) * _tabWidth - _viewport / 2;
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
    final slant = r.rw(7);
    final tabs = widget.tabs;
    final selected = widget.selectedIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.maxWidth;
        _tabWidth = fitOrScrollItemWidth(
          available: _viewport,
          count: tabs.length,
          minItemWidth: r.rw(
            widget.minTabWidth ??
                (onHero
                    ? HomeFolderTabsPanel._minHeroTabWidth
                    : HomeFolderTabsPanel._minTabWidth),
          ),
        );
        final total = _tabWidth * tabs.length;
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
                        topRadius: r.rw(14),
                        flare: r.rw(10),
                        inactiveTop: r.rw(5),
                        onHero: onHero,
                        activeColor: widget.heroColor,
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < tabs.length; i++)
                            SizedBox(
                              key: Key('folder-tab-$i'),
                              width: _tabWidth,
                              child: _FolderTabContent(
                                tab: tabs[i],
                                selected: i == selected,
                                topInset: i == selected ? 0 : r.rw(5),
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
    required this.topRadius,
    required this.flare,
    required this.inactiveTop,
    this.onHero = false,
    this.activeColor,
  }) : super(repaint: Listenable.merge([position, activeColor]));

  final bool onHero;
  final ValueListenable<Color>? activeColor;

  final int count;
  final Animation<double> position;
  final double slant;
  final double topRadius;
  final double flare;
  final double inactiveTop;

  Path _tab(Size size, double at, {required bool active}) {
    final w = size.width / count;
    final gap = active ? 0.0 : 2.5;
    final x0 = w * at + gap;
    final x1 = w * (at + 1) - gap;
    final h = size.height;
    final top = active ? 0.0 : inactiveTop;
    final tabH = h - top;
    // Edge tabs keep a straight outer side so they line up with the panel.
    final leftness = at.clamp(0.0, 1.0);
    final rightness = (count - 1 - at).clamp(0.0, 1.0);
    final ls = slant * leftness;
    final rs = slant * rightness;
    final lf = active ? flare * leftness : 0.0;
    final rf = active ? flare * rightness : 0.0;
    final rt = topRadius;

    final path = Path()..moveTo(x0 - lf, h + (active ? 1 : 0));
    if (lf > 0) {
      path.quadraticBezierTo(x0, h, x0 + ls * lf / tabH, h - lf);
    } else {
      path.lineTo(x0, h);
    }
    path
      ..lineTo(x0 + ls - ls * rt / tabH, top + rt)
      ..quadraticBezierTo(x0 + ls, top, x0 + ls + rt, top)
      ..lineTo(x1 - rs - rt, top)
      ..quadraticBezierTo(x1 - rs, top, x1 - rs + rs * rt / tabH, top + rt);
    if (rf > 0) {
      path
        ..lineTo(x1 - rs * rf / tabH, h - rf)
        ..quadraticBezierTo(x1, h, x1 + rf, h + 1);
    } else {
      path.lineTo(x1, h + (active ? 1 : 0));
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

  @override
  void paint(Canvas canvas, Size size) {
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (var i = 0; i < count; i++) {
      final path = _tab(size, i.toDouble(), active: false);
      final bounds = path.getBounds();
      canvas
        ..drawPath(path, Paint()..shader = _fade(bounds, 0.09, 0.02))
        ..drawPath(path, rim..shader = _fade(bounds, 0.22, 0.06));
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
      // The rim stops short of the foot, so tab and panel stay one shape.
      ..clipRect(Rect.fromLTRB(-40, -40, size.width + 40, size.height - 2))
      ..drawPath(active, rim..shader = _fade(bounds, 0.45, 0.1))
      ..restore();
  }

  @override
  bool shouldRepaint(FolderTabsPainter old) =>
      old.count != count ||
      old.slant != slant ||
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
