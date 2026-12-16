import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../visual_search/presentation/visual_search_camera_modal.dart';
import '../../../search/presentation/voice_search_sheet.dart';

class HomeSearchBar extends StatefulWidget {
  const HomeSearchBar({
    super.key,
    required this.controller,
    this.focusNode,
    this.onSubmitted,
    this.onChanged,
    this.onTap,
    this.hint = 'Search products, shops, places',
    this.sideInset,
    this.onBack,
    this.showCamera = true,
    this.showMic = true,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  /// Set when the bar only opens search elsewhere, so it can't be typed in.
  final VoidCallback? onTap;
  final String hint;

  /// Space left and right of the pill; pages that place it themselves pass 0.
  final double? sideInset;

  /// On a search page: a back chevron takes the magnifier's place.
  final VoidCallback? onBack;

  /// Visual search only finds shop products, so other searches hide it.
  final bool showCamera;
  final bool showMic;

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
  static const _animationDuration = Duration(milliseconds: 350);

  /// Puts what the user said in the bar and searches it.
  Future<void> _voiceSearch() async {
    final words = await VoiceSearchSheet.show(context);
    if (!mounted || words == null) return;
    widget.controller
      ..text = words
      ..selection = TextSelection.collapsed(offset: words.length);
    widget.onSubmitted?.call(words);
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
      padding: EdgeInsets.symmetric(horizontal: widget.sideInset ?? r.rw(12)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          r.rw(widget.onBack != null ? 6 : 14),
          r.rh(2),
          r.rw(6),
          r.rh(2),
        ),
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
            // Keeps the height when there is no trailing icon.
            SizedBox(height: r.rw(32)),
            if (widget.onBack != null)
              _BarIcon(
                key: const Key('search-bar-back'),
                icon: CupertinoIcons.back,
                tooltip: 'Back',
                onTap: widget.onBack!,
              )
            else
              GestureDetector(
                onTap:
                    widget.onTap ??
                    () => widget.onSubmitted?.call(widget.controller.text),
                behavior: HitTestBehavior.opaque,
                child: Icon(
                  LucideIcons.search,
                  size: r.iconMd,
                  color: AppColors.textMuted,
                ),
              ),
            HGapPx(widget.onBack != null ? 4 : 10),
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
                              widget.hint,
                              key: ValueKey(widget.hint),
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
                    readOnly: widget.onTap != null,
                    onTap: widget.onTap,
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
            // Only while there is something to clear.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  // Part of the field, so clearing keeps the keyboard up.
                  : TextFieldTapRegion(
                      child: _BarIcon(
                        key: const Key('search-bar-clear'),
                        icon: LucideIcons.x,
                        tooltip: 'Clear search',
                        onTap: () {
                          widget.controller.clear();
                          widget.onChanged?.call('');
                        },
                      ),
                    ),
            ),
            if (widget.showMic)
              _BarIcon(
                key: const Key('home-search-mic'),
                icon: LucideIcons.mic,
                tooltip: 'Voice search',
                onTap: _voiceSearch,
              ),
            if (widget.showCamera) ...[
              const _BarDivider(),
              _BarIcon(
                key: const Key('home-search-camera'),
                icon: LucideIcons.camera,
                tooltip: 'Visual search',
                onTap: () => VisualSearchCameraModal.show(context),
              ),
            ],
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
