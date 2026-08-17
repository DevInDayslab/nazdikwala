import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/messages_models.dart';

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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(14),
          ),
          child: Row(
            children: [
              _ConversationAvatar(
                conversation: conversation,
                size: avatarSize,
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
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        HGapPx(8),
                        Text(
                          conversation.timeLabel,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: conversation.isRead
                                ? AppColors.textMuted
                                : AppColors.homeNavActive,
                          ),
                        ),
                      ],
                    ),
                    VGapPx(4),
                    Text(
                      conversation.lastMessagePreview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                      ),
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

class _ConversationAvatar extends StatelessWidget {
  const _ConversationAvatar({
    required this.conversation,
    required this.size,
  });

  final Conversation conversation;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (conversation.imageUrl != null) {
      return ClipOval(
        child: HomeCardImage(
          width: size,
          height: size,
          imageColor: conversation.avatarColor ?? AppColors.border,
          placeholderIcon: conversation.avatarIcon ?? Icons.store,
          imageUrl: conversation.imageUrl,
          borderRadius: BorderRadius.circular(size / 2),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: conversation.avatarColor ?? AppColors.border,
        shape: BoxShape.circle,
      ),
      child: Icon(
        conversation.avatarIcon ?? Icons.chat_bubble_outline,
        size: r.sp(20),
        color: conversation.iconColor ?? AppColors.textSecondary,
      ),
    );
  }
}
