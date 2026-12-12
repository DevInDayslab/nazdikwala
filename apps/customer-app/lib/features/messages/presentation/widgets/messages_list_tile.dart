import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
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
    final avatarSize = r.rw(48);
    final isUnread = conversation.hasUnread;
    final unreadCount = conversation.unreadCount;
    final preview = conversation.lastMessagePreview.trim();
    final radius = BorderRadius.circular(r.radiusLg);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: EdgeInsets.all(r.rw(12)),
          decoration: BoxDecoration(
            color: isUnread ? AppColors.navySoft : AppColors.surface,
            borderRadius: radius,
            border: Border.all(
              color: isUnread ? AppColors.navySoft : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              ConversationAvatar(
                conversation: conversation,
                size: avatarSize,
                showOnlineIndicator:
                    conversation.kind == ConversationKind.seller &&
                    conversation.isOnline,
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
                            style: AppText.title(context),
                          ),
                        ),
                        HGapPx(8),
                        Text(
                          conversation.timeLabel,
                          style: AppText.caption(
                            context,
                            color: isUnread
                                ? AppColors.brandOrange
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    VGapPx(4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview.isEmpty ? 'No messages yet' : preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption(
                              context,
                              color: isUnread
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          HGapPx(8),
                          Badge(
                            backgroundColor: AppColors.brandOrange,
                            label: Text(
                              unreadCount > 99
                                  ? '99+'
                                  : '${unreadCount > 0 ? unreadCount : 1}',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
