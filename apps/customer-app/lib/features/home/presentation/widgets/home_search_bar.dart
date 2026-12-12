import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../search/presentation/shop_qr_scanner_modal.dart';
import '../../../search/presentation/widgets/search_bar_camera_search_icon.dart';
import '../../../visual_search/presentation/visual_search_camera_modal.dart';

class HomeSearchBar extends StatefulWidget {
  const HomeSearchBar({
    super.key,
    required this.controller,
    this.focusNode,
    this.onSubmitted,
    this.onChanged,
    this.onCameraTap,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onCameraTap;

  static double heightFor(BuildContext context) {
    final r = context.r;
    return math.max(
      r.rw(48),
      MediaQuery.textScalerOf(context).scale(r.sp(14)) * 2.6,
    );
  }

  @override
  State<HomeSearchBar> createState() => _HomeSearchBarState();
}

class _HomeSearchBarState extends State<HomeSearchBar> {
  static const _placeholders = ['Search products, shops, places'];

  static const _cycleDuration = Duration(seconds: 2);
  static const _animationDuration = Duration(milliseconds: 350);

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_placeholders.length < 2) return;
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
    final placeholderStyle = GoogleFonts.figtree(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(2), r.rw(6), r.rh(2)),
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
                    focusNode: widget.focusNode,
                    textInputAction: TextInputAction.search,
                    onSubmitted: widget.onSubmitted,
                    onChanged: widget.onChanged,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    cursorColor: AppColors.homeNavActive,
                    style: GoogleFonts.figtree(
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
                      contentPadding: EdgeInsets.symmetric(vertical: r.rh(7)),
                    ),
                  ),
                ],
              ),
            ),
            _BarIcon(
              key: const Key('home-search-mic'),
              icon: LucideIcons.mic,
              tooltip: 'Voice search',
              onTap: () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Voice search is coming soon')),
                ),
            ),
            const _BarDivider(),
            SearchBarCameraSearchIcon(
              controller: widget.controller,
              size: 32,
              idleColor: AppColors.navy,
              onCameraTap:
                  widget.onCameraTap ??
                  () => VisualSearchCameraModal.show(context),
              onSearchTap: () =>
                  widget.onSubmitted?.call(widget.controller.text),
            ),
            const _BarDivider(),
            _BarIcon(
              key: const Key('home-search-scan'),
              icon: LucideIcons.scan,
              tooltip: 'Scan shop QR',
              onTap: () => ShopQrScannerModal.show(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: r.rw(20),
        child: SizedBox(
          width: r.rw(32),
          height: r.rw(32),
          child: Icon(icon, size: r.iconMd, color: AppColors.navy),
        ),
      ),
    );
  }
}

class _BarDivider extends StatelessWidget {
  const _BarDivider();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: 1,
      height: r.rw(22),
      margin: EdgeInsets.symmetric(horizontal: r.rw(2)),
      color: AppColors.border,
    );
  }
}
