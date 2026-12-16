import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/messages_models.dart';

class ConversationAvatar extends StatelessWidget {
  const ConversationAvatar({
    super.key,
    required this.conversation,
    required this.size,
    this.onDarkHeader = false,
    this.showOnlineIndicator = false,
    this.isOnline,
  });

  final Conversation conversation;
  final double size;
  final bool onDarkHeader;
  final bool showOnlineIndicator;
  final bool? isOnline;

  bool get _isOnline => isOnline ?? conversation.isOnline;

  /// A shop without a photo shows its first letter.
  bool get _showInitial =>
      conversation.kind == ConversationKind.seller &&
      conversation.title.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    Widget avatar;
    if (conversation.imageUrl != null) {
      avatar = ClipOval(
        child: HomeCardImage(
          width: size,
          height: size,
          imageColor: conversation.avatarColor ?? AppColors.border,
          placeholderIcon: conversation.avatarIcon ?? LucideIcons.store,
          imageUrl: conversation.imageUrl,
          borderRadius: BorderRadius.circular(size / 2),
        ),
      );
    } else {
      avatar = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: onDarkHeader
              ? Colors.white.withValues(alpha: 0.18)
              : _showInitial
              ? AppColors.navySoft
              : conversation.avatarColor ?? AppColors.border,
          shape: BoxShape.circle,
          border: onDarkHeader
              ? Border.all(color: Colors.white.withValues(alpha: 0.25))
              : null,
        ),
        alignment: Alignment.center,
        child: _showInitial
            ? Text(
                conversation.title.trim().characters.first.toUpperCase(),
                style: AppText.headline(
                  context,
                  color: onDarkHeader ? Colors.white : AppColors.navy,
                ),
              )
            : Icon(
                conversation.avatarIcon ?? LucideIcons.messageCircle,
                size: r.sp(size > 44 ? 20 : 18),
                color: onDarkHeader
                    ? Colors.white
                    : conversation.iconColor ?? AppColors.textSecondary,
              ),
      );
    }

    if (!showOnlineIndicator) {
      return avatar;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: r.rw(12),
            height: r.rw(12),
            decoration: BoxDecoration(
              color: _isOnline ? AppColors.success : const Color(0xFF9CA3AF),
              shape: BoxShape.circle,
              border: Border.all(
                color: onDarkHeader
                    ? AppColors.homeNavActive
                    : AppColors.surface,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String conversationKindLabel(ConversationKind kind) {
  return switch (kind) {
    ConversationKind.seller => 'Seller',
    ConversationKind.support => 'Support',
    ConversationKind.orderUpdate => 'Order',
    ConversationKind.buySell => 'Buy & Sell',
  };
}

Color conversationKindColor(ConversationKind kind) {
  return switch (kind) {
    ConversationKind.seller => AppColors.homeNavActive,
    ConversationKind.support => const Color(0xFF7C3AED),
    ConversationKind.orderUpdate => AppColors.brandOrange,
    ConversationKind.buySell => AppColors.success,
  };
}

Color conversationKindBgColor(ConversationKind kind) {
  return switch (kind) {
    ConversationKind.seller => AppColors.homeNavActive.withValues(alpha: 0.1),
    ConversationKind.support => const Color(0xFFF5F3FF),
    ConversationKind.orderUpdate => AppColors.warningBg,
    ConversationKind.buySell => AppColors.successBg,
  };
}
