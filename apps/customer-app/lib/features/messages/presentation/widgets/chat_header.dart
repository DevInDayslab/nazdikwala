import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/messages_models.dart';

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.conversation,
    required this.onBack,
    this.onCall,
  });

  final Conversation conversation;
  final VoidCallback onBack;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final avatarSize = r.rw(40);

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.rw(8),
        r.rh(8),
        r.rw(12),
        r.rh(16),
      ),
      decoration: BoxDecoration(
        color: AppColors.homeNavActive,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(r.radiusXl),
          bottomRight: Radius.circular(r.radiusXl),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              LucideIcons.arrowLeft,
              size: r.iconMd,
              color: Colors.white,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          HGapPx(8),
          _ConversationAvatar(
            conversation: conversation,
            size: avatarSize,
          ),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversation.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (conversation.replyTimeLabel != null) ...[
                  VGapPx(2),
                  Text(
                    conversation.replyTimeLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onCall != null)
            IconButton(
              onPressed: onCall,
              icon: Icon(
                LucideIcons.phone,
                size: r.iconSm,
                color: Colors.white,
              ),
              padding: EdgeInsets.all(r.rw(8)),
              constraints: const BoxConstraints(),
            ),
        ],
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
        color: Colors.white.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(
        conversation.avatarIcon ?? Icons.chat_bubble_outline,
        size: r.sp(18),
        color: conversation.iconColor ?? Colors.white,
      ),
    );
  }
}
