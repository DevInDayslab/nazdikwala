import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../visual_search/presentation/visual_search_camera_modal.dart';

class HomeSearchBar extends StatefulWidget {
  const HomeSearchBar({
    super.key,
    this.onSearchTap,
  });

  final VoidCallback? onSearchTap;

  @override
  State<HomeSearchBar> createState() => _HomeSearchBarState();
}

class _HomeSearchBarState extends State<HomeSearchBar> {
  static const _placeholders = [
    'Search Products',
    'Search Shops',
    'Search Services',
    'Search Jobs',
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

  void _openSearch(BuildContext context) {
    if (widget.onSearchTap != null) {
      widget.onSearchTap!();
      return;
    }
    context.push(AppRoutes.search);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final actionSize = r.rw(40);
    final placeholderStyle = GoogleFonts.inter(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openSearch(context),
          borderRadius: BorderRadius.circular(r.rw(28)),
          child: Ink(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(6), r.rw(6), r.rh(6)),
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
                            if (currentChild != null) currentChild,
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
                  onTap: () => VisualSearchCameraModal.show(context),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: r.rw(36),
                    height: r.rw(36),
                    child: Center(
                      child: Icon(
                        LucideIcons.camera,
                        size: r.sp(18),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                HGapPx(4),
                Container(
                  width: actionSize,
                  height: actionSize,
                  decoration: const BoxDecoration(
                    color: AppColors.homeNavActive,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.search,
                    size: r.sp(18),
                    color: Colors.white,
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
