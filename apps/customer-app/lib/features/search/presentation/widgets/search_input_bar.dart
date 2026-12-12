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
    this.focusNode,
    this.onSubmitted,
    this.onChanged,
    this.onQrTap,
    this.hints = const [
      'Search Products',
      'Search Services',
      'Search Jobs',
      'Search Shops',
    ],
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onQrTap;

  /// Placeholder texts, cycled when there is more than one.
  final List<String> hints;

  @override
  State<SearchInputBar> createState() => _SearchInputBarState();
}

class _SearchInputBarState extends State<SearchInputBar> {
  static const _cycleDuration = Duration(seconds: 2);
  static const _animationDuration = Duration(milliseconds: 350);

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_cycleDuration, (_) {
      if (!mounted || widget.hints.length < 2) return;
      setState(() {
        _index = (_index + 1) % widget.hints.length;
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
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Container(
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
                              widget.hints[_index % widget.hints.length],
                              key: ValueKey(
                                widget.hints[_index % widget.hints.length],
                              ),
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
              key: const Key('explore-search-mic'),
              icon: LucideIcons.mic,
              label: 'Voice search',
              onTap: () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Voice search is coming soon')),
                ),
            ),
            Container(
              width: 1,
              height: r.rw(22),
              margin: EdgeInsets.symmetric(horizontal: r.rw(2)),
              color: AppColors.border,
            ),
            _BarIcon(
              key: const Key('explore-search-scan'),
              icon: LucideIcons.scan,
              label: 'Scan shop QR',
              onTap: widget.onQrTap,
            ),
          ],
        ),
      ),
    );
  }
}

/// The same trailing icon as the Home search bar.
class _BarIcon extends StatelessWidget {
  const _BarIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Tooltip(
      message: label,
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
