import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

class AppSearchBar extends StatefulWidget {
  const AppSearchBar({
    super.key,
    required this.onChanged,
    required this.hintText,
  });

  final ValueChanged<String> onChanged;
  final String hintText;

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  final _controller = TextEditingController();
  bool _hasText = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
    setState(() => _hasText = false);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      constraints: BoxConstraints(minHeight: r.rw(48)),
      padding: EdgeInsets.symmetric(horizontal: r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: r.iconSm, color: AppColors.textMuted),
          HGapPx(10),
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (value) {
                setState(() => _hasText = value.isNotEmpty);
                widget.onChanged(value);
              },
              style: GoogleFonts.figtree(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: GoogleFonts.figtree(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
                contentPadding: EdgeInsets.symmetric(vertical: r.rh(10)),
              ),
            ),
          ),
          if (_hasText)
            GestureDetector(
              onTap: _clear,
              child: Padding(
                padding: EdgeInsets.all(r.rw(4)),
                child: Icon(
                  LucideIcons.circleX,
                  size: r.sp(16),
                  color: AppColors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
