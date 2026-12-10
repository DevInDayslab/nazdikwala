import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class SearchBarCameraSearchIcon extends StatelessWidget {
  const SearchBarCameraSearchIcon({
    super.key,
    required this.controller,
    required this.onCameraTap,
    required this.onSearchTap,
    this.idleColor,
    this.size = 36,
    this.activeColor,
  });

  final TextEditingController controller;
  final VoidCallback? onCameraTap;
  final VoidCallback? onSearchTap;
  final Color? idleColor;

  /// Tap-target edge in design points.
  final double size;
  final Color? activeColor;

  static const _duration = Duration(milliseconds: 340);
  static const _searchKey = ValueKey(true);
  static const _cameraKey = ValueKey(false);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final idle = idleColor ?? AppColors.textMuted;
    final active = activeColor ?? AppColors.homeNavActive;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasQuery = value.text.isNotEmpty;
        return GestureDetector(
          onTap: hasQuery ? onSearchTap : onCameraTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: r.rw(size),
            height: r.rw(size),
            child: ClipRect(
              child: AnimatedSwitcher(
                duration: _duration,
                switchInCurve: Curves.easeInOutCubic,
                switchOutCurve: Curves.easeInOutCubic,
                layoutBuilder: (currentChild, previousChildren) {
                  return Stack(
                    alignment: Alignment.center,
                    children: <Widget>[...previousChildren, ?currentChild],
                  );
                },
                transitionBuilder: (child, animation) {
                  final isSearch = child.key == _searchKey;
                  final begin = isSearch
                      ? const Offset(0, 1)
                      : const Offset(0, -1);
                  final offset = Tween<Offset>(
                    begin: begin,
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(position: offset, child: child),
                  );
                },
                child: Icon(
                  hasQuery ? LucideIcons.search : LucideIcons.camera,
                  key: hasQuery ? _searchKey : _cameraKey,
                  size: r.sp(18),
                  color: hasQuery ? active : idle,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
