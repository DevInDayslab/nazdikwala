import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.onSend,
    this.enabled = true,
    this.placeholder = 'Type a message...',
  });

  final ValueChanged<String> onSend;
  final bool enabled;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _ChatInputBarStateful(
      onSend: onSend,
      enabled: enabled,
      placeholder: placeholder,
      r: r,
    );
  }
}

class _ChatInputBarStateful extends StatefulWidget {
  const _ChatInputBarStateful({
    required this.onSend,
    required this.enabled,
    required this.placeholder,
    required this.r,
  });

  final ValueChanged<String> onSend;
  final bool enabled;
  final String placeholder;
  final AppResponsive r;

  @override
  State<_ChatInputBarStateful> createState() => _ChatInputBarStatefulState();
}

class _ChatInputBarStatefulState extends State<_ChatInputBarStateful> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.enabled) {
      return;
    }
    final text = _controller.text;
    if (text.trim().isEmpty) {
      return;
    }
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.rw(16),
        r.rh(10),
        r.rw(16),
        r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: widget.enabled,
                onSubmitted: (_) => _submit(),
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.background,
                  hintText: widget.placeholder,
                  hintStyle: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: r.rw(16),
                    vertical: r.rh(12),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.radiusXl),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.radiusXl),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.radiusXl),
                    borderSide: BorderSide(
                      color: AppColors.homeNavActive.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ),
            HGapPx(10),
            Material(
              color: widget.enabled
                  ? AppColors.homeNavActive
                  : AppColors.textMuted,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: widget.enabled ? _submit : null,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: r.rw(44),
                  height: r.rw(44),
                  child: Icon(
                    LucideIcons.arrowRight,
                    size: r.iconSm,
                    color: Colors.white,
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

class ChatReadOnlyNotice extends StatelessWidget {
  const ChatReadOnlyNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(16),
        vertical: r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
