import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/messages_models.dart';
import 'conversation_avatar.dart';

class MessagesListTile extends StatelessWidget {
  const MessagesListTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final Conversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(52);
    final isUnread = conversation.hasUnread;
    final unreadCount = conversation.unreadCount;
    final kindColor = conversationKindColor(conversation.kind);
    final kindBg = conversationKindBgColor(conversation.kind);

    return Material(
      color: isUnread
          ? AppColors.homeNavActive.withValues(alpha: 0.03)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(13),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConversationAvatar(
                conversation: conversation,
                size: avatarSize,
                showOnlineIndicator:
                    conversation.kind == ConversationKind.seller,
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(15),
                              fontWeight:
                                  isUnread ? FontWeight.w800 : FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        HGapPx(8),
                        Text(
                          conversation.timeLabel,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(11),
                            fontWeight:
                                isUnread ? FontWeight.w700 : FontWeight.w500,
                            color: isUnread
                                ? AppColors.homeNavActive
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    VGapPx(6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(7),
                            vertical: r.rh(2),
                          ),
                          decoration: BoxDecoration(
                            color: kindBg,
                            borderRadius: BorderRadius.circular(r.radiusSm),
                          ),
                          child: Text(
                            conversationKindLabel(conversation.kind),
                            style: GoogleFonts.inter(
                              fontSize: r.sp(9),
                              fontWeight: FontWeight.w700,
                              color: kindColor,
                            ),
                          ),
                        ),
                        HGapPx(8),
                        Expanded(
                          child: Text(
                            conversation.lastMessagePreview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(12),
                              fontWeight: isUnread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isUnread
                                  ? AppColors.textSecondary
                                  : AppColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          HGapPx(8),
                          Container(
                            constraints: BoxConstraints(minWidth: r.rw(20)),
                            height: r.rw(20),
                            padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
                            decoration: BoxDecoration(
                              color: AppColors.homeNavActive,
                              borderRadius: BorderRadius.circular(r.rw(999)),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              unreadCount > 99
                                  ? '99+'
                                  : '${unreadCount > 0 ? unreadCount : 1}',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(10),
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(16),
                color: AppColors.textMuted.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
