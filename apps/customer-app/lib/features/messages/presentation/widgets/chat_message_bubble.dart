import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/messages_formatters.dart';
import '../../data/messages_models.dart';

class ChatMessageList extends StatelessWidget {
  const ChatMessageList({
    super.key,
    required this.messages,
  });

  final List<ChatMessage> messages;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        r.rw(16),
        r.rh(16),
        r.rw(16),
        r.rh(8),
      ),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final showDivider =
            MessagesFormatters.shouldShowDayDivider(messages, index);

        return Column(
          children: [
            if (showDivider) ...[
              ChatDayDivider(label: MessagesFormatters.dayDividerLabel(
                message.timestamp,
              )),
              VGapPx(16),
            ],
            ChatMessageBubble(message: message),
            VGapPx(12),
          ],
        );
      },
    );
  }
}

class ChatDayDivider extends StatelessWidget {
  const ChatDayDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: r.rw(14),
          vertical: r.rh(6),
        ),
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(r.radiusXl),
        ),
        child: Text(
          label,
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

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isCustomer = message.sender == MessageSender.customer;
    final isSystem = message.sender == MessageSender.system;
    final align = isCustomer || isSystem
        ? Alignment.centerLeft
        : Alignment.centerRight;

    final backgroundColor = isCustomer || isSystem
        ? AppColors.surface
        : AppColors.homeNavActive;
    final textColor = isCustomer || isSystem
        ? AppColors.textPrimary
        : Colors.white;

    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(r.radiusLg),
      topRight: Radius.circular(r.radiusLg),
      bottomLeft: Radius.circular(isCustomer || isSystem ? r.rw(4) : r.radiusLg),
      bottomRight: Radius.circular(
        isCustomer || isSystem ? r.radiusLg : r.rw(4),
      ),
    );

    return Align(
      alignment: align,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: r.w(0.72)),
        child: Column(
          crossAxisAlignment: isCustomer || isSystem
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(14),
                vertical: r.rh(10),
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: borderRadius,
                boxShadow: isCustomer || isSystem
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: r.rw(6),
                          offset: Offset(0, r.rh(2)),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                message.text,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w400,
                  color: textColor,
                  height: 1.4,
                ),
              ),
            ),
            VGapPx(4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  MessagesFormatters.bubbleTimeLabel(message.timestamp),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
                if (!isCustomer && !isSystem && message.isRead) ...[
                  HGapPx(4),
                  Icon(
                    LucideIcons.checkCheck,
                    size: r.sp(12),
                    color: AppColors.homeNavActive,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
