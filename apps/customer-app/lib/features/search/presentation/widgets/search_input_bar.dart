import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class SearchInputBar extends StatefulWidget {
  const SearchInputBar({
    super.key,
    required this.controller,
    this.onSubmitted,
    this.onClear,
    this.onCameraTap,
    this.onQrTap,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onCameraTap;
  final VoidCallback? onQrTap;

  @override
  State<SearchInputBar> createState() => _SearchInputBarState();
}

class _SearchInputBarState extends State<SearchInputBar> {
  static const _placeholders = [
    'Search Products',
    'Search Services',
    'Search Jobs',
    'Search Shops',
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
    final placeholderStyle = GoogleFonts.inter(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
      child: Container(
        padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(4), r.rw(6), r.rh(4)),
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
            GestureDetector(
              onTap: () => widget.onSubmitted?.call(widget.controller.text),
              behavior: HitTestBehavior.opaque,
              child: Icon(
                LucideIcons.search,
                size: r.iconMd,
                color: AppColors.textMuted,
              ),
            ),
            HGapPx(10),
            Expanded(
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: widget.controller,
                    builder: (context, value, _) {
                      if (value.text.isNotEmpty) {
                        return const SizedBox.shrink();
                      }
                      return IgnorePointer(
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
                      );
                    },
                  ),
                  TextField(
                    controller: widget.controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: AppColors.homeNavActive,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      fillColor: Colors.transparent,
                      contentPadding: EdgeInsets.symmetric(vertical: r.rh(10)),
                    ),
                  ),
                ],
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) {
                if (value.text.isEmpty) {
                  return const SizedBox.shrink();
                }
                return GestureDetector(
                  onTap: widget.onClear,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
                    child: Icon(
                      LucideIcons.x,
                      size: r.sp(16),
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              },
            ),
            GestureDetector(
              onTap: widget.onQrTap,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: r.rw(36),
                height: r.rw(36),
                child: Center(
                  child: Icon(
                    LucideIcons.qrCode,
                    size: r.sp(18),
                    color: AppColors.homeNavActive,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: widget.onCameraTap,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: r.rw(36),
                height: r.rw(36),
                child: Center(
                  child: Icon(
                    LucideIcons.camera,
                    size: r.sp(18),
                    color: AppColors.homeNavActive,
                  ),
                ),
              ),
            ),
            HGapPx(4),
            GestureDetector(
              onTap: () => widget.onSubmitted?.call(widget.controller.text),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: r.rw(40),
                height: r.rw(40),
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
            ),
          ],
        ),
      ),
    );
  }
}
