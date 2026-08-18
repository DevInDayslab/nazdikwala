import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class MessagesSearchBar extends StatefulWidget {
  const MessagesSearchBar({
    super.key,
    required this.onChanged,
    this.hintText = 'Search chats, orders, sellers...',
  });

  final ValueChanged<String> onChanged;
  final String hintText;

  @override
  State<MessagesSearchBar> createState() => _MessagesSearchBarState();
}

class _MessagesSearchBarState extends State<MessagesSearchBar> {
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
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.search,
            size: r.iconSm,
            color: AppColors.textMuted,
          ),
          HGapPx(10),
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (value) {
                setState(() => _hasText = value.isNotEmpty);
                widget.onChanged(value);
              },
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: GoogleFonts.inter(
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
