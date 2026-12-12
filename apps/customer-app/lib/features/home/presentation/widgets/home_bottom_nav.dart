import 'package:cupertino_native/cupertino_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'late_night_intro.dart';

enum HomeNavItem { home, search, categories, cart, profile }

/// Bottom bar. iOS uses the native UITabBar (Liquid Glass on iOS 26), with
/// Late Night Deals as a separate native glass button. Other platforms use a
/// lightweight custom bar. Page content scrolls underneath (`extendBody`).
class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    this.selected = HomeNavItem.home,
    this.cartBadgeCount = 0,
    this.onItemSelected,
    this.onLateNightTap,
    this.onSubPage = false,
    this.lateNightOpen = false,
  });

  final HomeNavItem selected;
  final int cartBadgeCount;
  final ValueChanged<HomeNavItem>? onItemSelected;
  final VoidCallback? onLateNightTap;

  /// True while a page is pushed on top of the selected tab, so tapping
  /// that tab again must still reach [onItemSelected] (to pop to its root).
  final bool onSubPage;

  /// The Late Night page is showing: the button skips the intro.
  final bool lateNightOpen;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _NativeIosNav(
        selected: selected,
        onSubPage: onSubPage,
        lateNightOpen: lateNightOpen,
        cartBadgeCount: cartBadgeCount,
        onItemSelected: onItemSelected,
        onLateNightTap: onLateNightTap,
      );
    }
    return _CustomNav(
      selected: selected,
      cartBadgeCount: cartBadgeCount,
      onItemSelected: onItemSelected,
      onLateNightTap: onLateNightTap,
      lateNightOpen: lateNightOpen,
    );
  }
}

class _NativeIosNav extends StatefulWidget {
  const _NativeIosNav({
    required this.selected,
    required this.onSubPage,
    this.lateNightOpen = false,
    required this.cartBadgeCount,
    this.onItemSelected,
    this.onLateNightTap,
  });

  final HomeNavItem selected;
  final bool onSubPage;

  /// The Late Night page is showing: the button skips the intro.
  final bool lateNightOpen;
  final int cartBadgeCount;
  final ValueChanged<HomeNavItem>? onItemSelected;
  final VoidCallback? onLateNightTap;

  @override
  State<_NativeIosNav> createState() => _NativeIosNavState();
}

class _NativeIosNavState extends State<_NativeIosNav> {
  /// Height of the visible glass pill inside the native bar's view; the
  /// circle uses it and top-aligns so both share one centre line.
  static const pillHeight = 61.0;

  /// Measured height of the native iOS 26 tab bar view.
  static const viewHeight = 83.0;

  /// Empty space the native view keeps on each side of its glass pill.
  static const pillInset = 21.0;

  static const _tabs = [
    HomeNavItem.home,
    HomeNavItem.search,
    HomeNavItem.categories,
    HomeNavItem.cart,
  ];

  void _onTap(int index) {
    widget.onItemSelected?.call(_tabs[index]);
  }

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexOf(widget.selected);
    final cart = widget.cartBadgeCount > 0
        ? 'Cart (${widget.cartBadgeCount > 99 ? '99+' : widget.cartBadgeCount})'
        : 'Cart';
    // The native bar already keeps its own space above the home
    // indicator, so only a small fixed gap is added (Apple's own apps float
    // the bar ~20pt above the screen edge).
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset > 0 ? 0 : 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CNTabBar(
                // Recreated when a sub-page opens/closes: the plugin can't update
                // to "no selection" in place, but starts cleanly with it.
                key: ValueKey(
                  'home-native-tab-bar-${widget.onSubPage || index < 0}',
                ),
                items: [
                  const CNTabBarItem(
                    label: 'Home',
                    icon: CNSymbol('house.fill'),
                  ),
                  const CNTabBarItem(
                    label: 'Explore',
                    icon: CNSymbol('safari'),
                  ),
                  const CNTabBarItem(
                    label: 'Categories',
                    icon: CNSymbol('square.grid.2x2'),
                  ),
                  CNTabBarItem(label: cart, icon: const CNSymbol('cart')),
                ],
                // The plugin drops taps on the index it thinks is current.
                // On a pushed page report none (-1): the native bar keeps
                // the tab highlighted, and a tap on it still pops to root.
                // Fixed: the plugin starts at 50 then grows to the native
                // 83 once measured, which made the whole bar jump.
                height: viewHeight,
                currentIndex: widget.onSubPage || index < 0 ? -1 : index,
                tint: AppColors.navy,
                onTap: _onTap,
              ),
            ),
            const SizedBox(width: 8),
            // Separate native glass circle: an action, not a tab.
            // The native view leaves empty space around its glass pill;
            // pull the circle into it so the gap matches the reference and
            // both outer margins stay equal.
            Transform.translate(
              offset: const Offset(-_NativeIosNavState.pillInset, 0),
              child: _IntroTrigger(
                onNavigate: widget.onLateNightTap,
                animate: !widget.lateNightOpen,
                builder: (play) => Semantics(
                  label: 'Late Night Deals',
                  button: true,
                  child: CNButton.icon(
                    key: const Key('home-late-night-pill'),
                    icon: const CNSymbol(
                      'moon.stars.fill',
                      size: 22,
                      color: Colors.white,
                    ),
                    size: _NativeIosNavState.pillHeight,
                    tint: AppColors.navy,
                    style: CNButtonStyle.prominentGlass,
                    onPressed: play,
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

/// Android/other: solid translucent bar, no backdrop blur (blur is costly
/// on lower-end Android GPUs).
class _CustomNav extends StatelessWidget {
  const _CustomNav({
    this.selected = HomeNavItem.home,
    this.cartBadgeCount = 0,
    this.onItemSelected,
    this.onLateNightTap,
    this.lateNightOpen = false,
  });

  final HomeNavItem selected;
  final bool lateNightOpen;
  final int cartBadgeCount;
  final ValueChanged<HomeNavItem>? onItemSelected;

  final VoidCallback? onLateNightTap;

  static const _barHeight = 68.0;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final height = r.rw(_barHeight);

    const items = [
      NavItemData(
        HomeNavItem.home,
        LucideIcons.house,
        Icons.home_rounded,
        'Home',
      ),
      NavItemData(
        HomeNavItem.search,
        LucideIcons.compass,
        Icons.explore_rounded,
        'Explore',
      ),
      NavItemData(
        HomeNavItem.categories,
        LucideIcons.layoutGrid,
        Icons.grid_view_rounded,
        'Categories',
      ),
      NavItemData(
        HomeNavItem.cart,
        LucideIcons.shoppingCart,
        Icons.shopping_cart_rounded,
        'Cart',
      ),
    ];

    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: r.rw(8)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              Expanded(
                child: _Glass(
                  borderRadius: BorderRadius.circular(height / 2),
                  child: Padding(
                    padding: EdgeInsets.all(r.rw(4)),
                    child: Row(
                      children: [
                        for (final data in items)
                          Expanded(
                            child: _NavItem(
                              data: data,
                              isSelected: selected == data.tab,
                              badgeCount: data.tab == HomeNavItem.cart
                                  ? cartBadgeCount
                                  : 0,
                              onTap: () => onItemSelected?.call(data.tab),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              HGapPx(8),
              _IntroTrigger(
                onNavigate: onLateNightTap,
                animate: !lateNightOpen,
                builder: (play) =>
                    _LateNightButton(height: height, onTap: play),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NavItemData {
  const NavItemData(this.tab, this.icon, this.activeIcon, this.label);

  final HomeNavItem tab;
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _Glass extends StatelessWidget {
  const _Glass({required this.borderRadius, required this.child});

  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: Colors.white.withValues(alpha: 0.96),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.data,
    required this.isSelected,
    this.badgeCount = 0,
    this.onTap,
  });

  final NavItemData data;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = isSelected ? AppColors.navy : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.navy.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(r.rw(30)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    isSelected ? data.activeIcon : data.icon,
                    key: ValueKey(isSelected),
                    size: r.sp(isSelected ? 24 : 22),
                    color: color,
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -r.rw(8),
                    top: -r.rw(5),
                    child: _Badge(count: badgeCount),
                  ),
              ],
            ),
            VGapPx(3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                data.label,
                maxLines: 1,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(10.5),
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  color: color,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      constraints: BoxConstraints(minWidth: r.rw(16)),
      padding: EdgeInsets.symmetric(horizontal: r.rw(4), vertical: r.rw(1.5)),
      decoration: const ShapeDecoration(
        color: AppColors.brandOrange,
        shape: StadiumBorder(),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: GoogleFonts.figtree(
          fontSize: r.sp(9),
          fontWeight: FontWeight.w700,
          color: Colors.white,
          height: 1.1,
        ),
      ),
    );
  }
}

class _LateNightButton extends StatelessWidget {
  const _LateNightButton({required this.height, this.onTap});

  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return SizedBox.square(
      dimension: height,
      child: Material(
        color: AppColors.navy,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          key: const Key('home-late-night-pill'),
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.nightlight_round, size: r.sp(20), color: Colors.white),
              VGapPx(2),
              Text(
                'Late Night',
                maxLines: 1,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(8.5),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gives the Late Night button a key to grow the intro card out of, and
/// hands it a tap handler that plays the intro before navigating.
class _IntroTrigger extends StatefulWidget {
  const _IntroTrigger({
    required this.onNavigate,
    required this.builder,
    this.animate = true,
  });

  final VoidCallback? onNavigate;
  final bool animate;
  final Widget Function(VoidCallback? play) builder;

  @override
  State<_IntroTrigger> createState() => _IntroTriggerState();
}

class _IntroTriggerState extends State<_IntroTrigger> {
  final _key = GlobalKey();
  bool _playing = false;

  Future<void> _play() async {
    final navigate = widget.onNavigate;
    if (navigate == null || _playing) return;
    _playing = true;
    await playLateNightIntro(context, origin: _key, onNavigate: navigate);
    // Allow another play once this one has handed off.
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      _playing = false;
    });
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: _key,
    child: widget.builder(
      widget.onNavigate == null
          ? null
          : (widget.animate ? _play : widget.onNavigate),
    ),
  );
}
