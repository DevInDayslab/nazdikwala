import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class ChatInputBar extends StatefulWidget {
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
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _canSend = false;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.enabled || !_canSend) return;
    final text = _controller.text;
    widget.onSend(text);
    _controller.clear();
    setState(() => _canSend = false);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.rw(12),
        r.rh(10),
        r.rw(12),
        r.rh(10),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: r.rw(10),
            offset: Offset(0, -r.rh(2)),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _ComposerIconButton(
              icon: LucideIcons.paperclip,
              onTap: widget.enabled
                  ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Attachments coming soon'),
                        ),
                      );
                    }
                  : null,
            ),
            HGapPx(8),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (value) {
                  final canSend = value.trim().isNotEmpty;
                  if (canSend != _canSend) {
                    setState(() => _canSend = canSend);
                  }
                },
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
                    horizontal: r.rw(14),
                    vertical: r.rh(11),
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
            HGapPx(8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Material(
                color: _canSend && widget.enabled
                    ? AppColors.homeNavActive
                    : AppColors.border,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: _canSend && widget.enabled ? _submit : null,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: r.rw(44),
                    height: r.rw(44),
                    child: Icon(
                      LucideIcons.send,
                      size: r.sp(16),
                      color: _canSend && widget.enabled
                          ? Colors.white
                          : AppColors.textMuted,
                    ),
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

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.background,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: r.rw(40),
          height: r.rw(40),
          child: Icon(
            icon,
            size: r.sp(16),
            color: onTap == null ? AppColors.textMuted : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class ChatReadOnlyNotice extends StatelessWidget {
  const ChatReadOnlyNotice({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        r.rw(14),
        r.rh(12),
        r.rw(14),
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
            Container(
              width: r.rw(34),
              height: r.rw(34),
              decoration: BoxDecoration(
                color: AppColors.warningBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.info,
                size: r.sp(15),
                color: AppColors.warning,
              ),
            ),
            HGapPx(10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              HGapPx(8),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.homeNavActive,
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(10),
                    vertical: r.rh(6),
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  actionLabel!,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
