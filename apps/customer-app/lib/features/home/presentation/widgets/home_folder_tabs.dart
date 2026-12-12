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
    this.uniformLabels = false,
  });

  /// Sizes every name to what the longest one needs, so none looks smaller.
  final bool uniformLabels;

  /// Over hero artwork: pictures above names, no panel of its own. The
  /// selected tab takes [heroColor] so it runs into the area below.
  final bool onHero;
  final ValueListenable<Color>? heroColor;

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final Widget child;

  /// Narrowest a tab may get before the row scrolls.
  final double? minTabWidth;

  static const tabHeight = 68.0;
  static const heroTabHeight = 80.0;
  static const _minHeroTabWidth = 104.0;
  static const _minTabWidth = 140.0;
  static const _panelRadius = 26.0;
  static const _imageSize = 34.0;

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

  /// The caption size at which the widest name fits [room].
  double? _sharedLabelSize(BuildContext context, double room) {
    final style = AppText.caption(
      context,
    ).copyWith(fontWeight: FontWeight.w600);
    var widest = 0.0;
    for (final tab in widget.tabs) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label.replaceFirst(' ', '\n'), style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    if (widest <= room || room <= 0) return null;
    return style.fontSize! * room / widest;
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
    final side = onHero ? 0.0 : r.rw(8);
    final slant = r.rw(7);
    final tabs = widget.tabs;
    final selected = widget.selectedIndex;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: LayoutBuilder(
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
          final labelSize = widget.uniformLabels && !onHero
              ? _sharedLabelSize(context, _tabWidth - slant * 2 - r.rw(48))
              : null;
          final total = _tabWidth * tabs.length;
          final scrolls = total > _viewport + 0.5;
          final radius = Radius.circular(
            r.rw(HomeFolderTabsPanel._panelRadius),
          );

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
                          topRadius: r.rw(16),
                          flare: r.rw(12),
                          inactiveTop: r.rw(6),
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
                                  topInset: i == selected ? 0 : r.rw(6),
                                  onHero: onHero,
                                  sideInset: slant,
                                  labelSize: labelSize,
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
                    color: AppColors.navy,
                    borderRadius: BorderRadius.only(
                      topLeft: scrolls || selected == 0 ? Radius.zero : radius,
                      topRight: scrolls || selected == tabs.length - 1
                          ? Radius.zero
                          : radius,
                      bottomLeft: radius,
                      bottomRight: radius,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: widget.child,
                ),
            ],
          );
        },
      ),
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
    final x0 = w * at;
    final x1 = x0 + w;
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

  @override
  void paint(Canvas canvas, Size size) {
    final inactive = Paint()
      ..color = onHero
          ? Colors.black.withValues(alpha: 0.22)
          : AppColors.tabInactive;
    final edge = Paint()
      ..color = onHero
          ? Colors.white.withValues(alpha: 0.22)
          : AppColors.border.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < count; i++) {
      final p = _tab(size, i.toDouble(), active: false);
      canvas
        ..drawPath(p, inactive)
        ..drawPath(p, edge);
    }
    canvas.drawPath(
      _tab(size, position.value, active: true),
      Paint()..color = activeColor?.value ?? AppColors.navy,
    );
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
    this.labelSize,
  });

  final bool onHero;
  final double? labelSize;

  final HomeFolderTab tab;
  final bool selected;
  final double topInset;
  final double sideInset;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final textColor = onHero
        ? Colors.white.withValues(alpha: selected ? 1 : 0.72)
        : selected
        ? Colors.white
        : AppColors.navy;
    final size = r.rw(onHero ? 36 : HomeFolderTabsPanel._imageSize);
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
        : tab.label.replaceFirst(' ', '\n');

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tab.onTap,
        child: onHero
            ? Padding(
                padding: EdgeInsets.fromLTRB(
                  sideInset,
                  topInset + r.rw(4),
                  sideInset,
                  r.rw(2),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecoratedBox(
                        // Soft light behind the selected picture.
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(
                                alpha: selected ? 0.35 : 0,
                              ),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
                          child: picture,
                        ),
                      ),
                      Text(
                        name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: AppText.caption(context, color: textColor)
                            .copyWith(
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              height: 1.15,
                            ),
                      ),
                    ],
                  ),
                ),
              )
            : Padding(
                padding: EdgeInsets.fromLTRB(
                  sideInset + r.rw(6),
                  topInset + r.rw(4),
                  sideInset + r.rw(2),
                  r.rw(4),
                ),
                child: Row(
                  children: [
                    picture,
                    HGapPx(6),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          name,
                          maxLines: 2,
                          style: AppText.caption(context, color: textColor)
                              .copyWith(
                                fontSize: labelSize,
                                fontWeight: FontWeight.w600,
                                height: 1.15,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
