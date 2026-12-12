import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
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
/// navy panel below as one seamless shape. The panel hosts [child]
/// (usually the search bar).
class HomeFolderTabsPanel extends StatelessWidget {
  const HomeFolderTabsPanel({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.child,
  });

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final Widget child;

  static const _tabHeight = 92.0;
  static const _panelRadius = 26.0;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final side = r.rw(8);
    final slant = r.rw(7);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: r.rw(_tabHeight),
            child: CustomPaint(
              painter: _FolderTabsPainter(
                count: tabs.length,
                selected: selectedIndex,
                slant: slant,
                topRadius: r.rw(16),
                flare: r.rw(12),
                inactiveTop: r.rw(6),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: _FolderTabContent(
                        tab: tabs[i],
                        selected: i == selectedIndex,
                        topInset: i == selectedIndex ? 0 : r.rw(6),
                        sideInset: slant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(0, r.rw(12), 0, r.rw(12)),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(
                  selectedIndex == 0 ? 0 : r.rw(_panelRadius),
                ),
                topRight: Radius.circular(
                  selectedIndex == tabs.length - 1 ? 0 : r.rw(_panelRadius),
                ),
                bottomLeft: Radius.circular(r.rw(_panelRadius)),
                bottomRight: Radius.circular(r.rw(_panelRadius)),
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _FolderTabsPainter extends CustomPainter {
  _FolderTabsPainter({
    required this.count,
    required this.selected,
    required this.slant,
    required this.topRadius,
    required this.flare,
    required this.inactiveTop,
  });

  final int count;
  final int selected;
  final double slant;
  final double topRadius;
  final double flare;
  final double inactiveTop;

  Path _tab(Size size, int i, {required bool active}) {
    final w = size.width / count;
    final x0 = w * i;
    final x1 = x0 + w;
    final h = size.height;
    final top = active ? 0.0 : inactiveTop;
    final tabH = h - top;
    // Edge tabs keep a straight outer side so they line up with the panel.
    final ls = i == 0 ? 0.0 : slant;
    final rs = i == count - 1 ? 0.0 : slant;
    final lf = active && i > 0 ? flare : 0.0;
    final rf = active && i < count - 1 ? flare : 0.0;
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
    final inactive = Paint()..color = AppColors.tabInactive;
    final edge = Paint()
      ..color = AppColors.border.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < count; i++) {
      if (i == selected) continue;
      final p = _tab(size, i, active: false);
      canvas
        ..drawPath(p, inactive)
        ..drawPath(p, edge);
    }
    if (selected >= 0 && selected < count) {
      canvas.drawPath(
        _tab(size, selected, active: true),
        Paint()..color = AppColors.navy,
      );
    }
  }

  @override
  bool shouldRepaint(_FolderTabsPainter old) =>
      old.selected != selected ||
      old.count != count ||
      old.slant != slant ||
      old.flare != flare;
}

class _FolderTabContent extends StatelessWidget {
  const _FolderTabContent({
    required this.tab,
    required this.selected,
    required this.topInset,
    required this.sideInset,
  });

  final HomeFolderTab tab;
  final bool selected;
  final double topInset;
  final double sideInset;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final textColor = selected ? Colors.white : AppColors.navy;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tab.onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          sideInset * 0.6,
          topInset + r.rw(8),
          sideInset * 0.6,
          r.rw(8),
        ),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => tab.imageAsset == null
                    ? Icon(tab.icon, size: c.maxHeight * 0.7, color: textColor)
                    : Image.asset(
                        tab.imageAsset!,
                        fit: BoxFit.contain,
                        cacheWidth: cachePx(c.maxWidth, dpr),
                        filterQuality: FilterQuality.medium,
                      ),
              ),
            ),
            VGapPx(4),
            SizedBox(
              height: r.sp(10.5) * 1.1 * 2,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.label.contains('/')
                        ? tab.label
                        : tab.label.replaceFirst(' ', '\n'),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(10.5),
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
