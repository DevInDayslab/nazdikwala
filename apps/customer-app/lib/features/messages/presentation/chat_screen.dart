import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../marketplace/presentation/p2p_chat_widgets.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../orders/presentation/order_track_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/messages_provider.dart';
import '../data/messages_models.dart';
import 'chat_safety_sheet.dart';
import 'widgets/chat_header.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/conversation_avatar.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.launchHint});

  final String conversationId;
  final ShopChatLaunchHint? launchHint;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  int _scrollToken = 0;
  var _isLoadingThread = true;
  var _resolveFailed = false;
  String? _resolvedConversationId;
  MessagesNotifier? _notifier;

  String get _activeConversationId =>
      _resolvedConversationId ?? widget.conversationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!isShopChatPlaceholderId(widget.conversationId)) {
        ref
            .read(messagesProvider.notifier)
            .markConversationReadLocally(widget.conversationId);
      }
      _initializeThread();
    });
  }

  @override
  void dispose() {
    final notifier = _notifier;
    if (notifier != null) {
      unawaited(notifier.stopLiveChat());
    }
    super.dispose();
  }

  Future<void> _initializeThread() async {
    final notifier = ref.read(messagesProvider.notifier);
    _notifier = notifier;
    setState(() {
      _isLoadingThread = true;
      _resolveFailed = false;
    });

    var conversationId = widget.conversationId;
    if (isShopChatPlaceholderId(conversationId)) {
      final shopId = shopIdFromChatPlaceholder(conversationId);
      try {
        conversationId = await notifier.openShopConversation(shopId);
        if (!mounted) return;
        setState(() => _resolvedConversationId = conversationId);
        notifier.markConversationReadLocally(conversationId);
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _resolveFailed = true;
          _isLoadingThread = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open chat: $error')));
        return;
      }
    }

    // Refreshes a Buy & Sell thread's item status and block state.
    if (ref
            .read(messagesProvider)
            .value
            ?.conversationById(conversationId)
            ?.kind ==
        ConversationKind.buySell) {
      unawaited(notifier.refresh());
    }

    unawaited(
      notifier.startLiveChat(conversationId).whenComplete(() {
        if (mounted) {
          setState(() => _isLoadingThread = false);
        }
      }),
    );
    unawaited(notifier.markConversationRead(conversationId));
  }

  void _sendMessage(String text) {
    final messenger = ScaffoldMessenger.of(context);
    unawaited(
      ref
          .read(messagesProvider.notifier)
          .sendMessage(_activeConversationId, text)
          .catchError((Object error) {
            messenger.showSnackBar(SnackBar(content: Text(error.toString())));
          }),
    );
    setState(() => _scrollToken++);
  }

  Conversation? _conversationForUi(MessagesState? state) {
    final fromState = state?.conversationById(_activeConversationId);
    if (fromState != null) return fromState;

    final hint = widget.launchHint;
    if (hint != null && isShopChatPlaceholderId(widget.conversationId)) {
      return hint.toPlaceholderConversation(
        conversationId: _activeConversationId,
      );
    }
    return null;
  }

  bool _canCompose(Conversation conversation) {
    if (!conversation.allowsReply) return false;
    if (isShopChatPlaceholderId(widget.conversationId)) {
      return _resolvedConversationId != null;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(messagesProvider, (previous, next) {
      final id = _activeConversationId;
      final prevCount = previous?.value?.messagesFor(id).length ?? 0;
      final nextCount = next.value?.messagesFor(id).length ?? 0;
      if (nextCount > prevCount && mounted) {
        setState(() => _scrollToken++);
      }
    });
    final asyncState = ref.watch(messagesProvider);
    final state = asyncState.value;
    final conversation = _conversationForUi(state);
    final messages = state?.messagesFor(_activeConversationId) ?? const [];

    if (conversation == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: context.r.headerPadding(),
                child: Row(children: [const AppBackButton()]),
              ),
              Expanded(
                child: _resolveFailed
                    ? const Center(
                        child: Text(
                          'Conversation not found',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : _isLoadingThread || asyncState.isLoading
                    ? const SkeletonChatBody()
                    : const Center(
                        child: Text(
                          'Conversation not found',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    }

    final loadingMessages =
        _isLoadingThread && messages.isEmpty && !_resolveFailed;
    final canCompose = _canCompose(conversation);

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final quickReplies = canCompose ? chatQuickRepliesFor(conversation) : null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              ChatHeader(
                conversation: conversation,
                onBack: () => popOrGoHome(context),
                onProfileTap: conversation.shopId == null
                    ? null
                    : () => openShopDetail(context, conversation.shopId!),
                onCall: conversation.shopId != null
                    ? () => launchPhoneCall(
                        conversation.peerPhone,
                        onError: (message) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(message)));
                        },
                      )
                    : null,
                onInfo: _headerInfoAction(context, conversation),
                onMore: conversation.kind == ConversationKind.buySell
                    ? () => showP2pSafetySheet(context, ref, conversation)
                    : conversation.shopId == null ||
                          isShopChatPlaceholderId(_activeConversationId)
                    ? null
                    : () => showChatSafetySheet(
                        context,
                        ref,
                        conversationId: _activeConversationId,
                        shopId: conversation.shopId!,
                        shopName: conversation.title,
                      ),
              ),
              if (conversation.kind == ConversationKind.buySell &&
                  !keyboardOpen)
                P2pChatBanner(listing: conversation.listing),
              Expanded(
                child: loadingMessages
                    ? const SkeletonChatBody()
                    : messages.isEmpty
                    ? ChatEmptyThreadState(conversation: conversation)
                    : ChatMessageList(
                        messages: messages,
                        scrollToBottomToken: _scrollToken,
                        peerAvatar: ConversationAvatar(
                          conversation: conversation,
                          size: context.r.rw(30),
                        ),
                      ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: quickReplies == null || keyboardOpen
                    ? const SizedBox(width: double.infinity)
                    : ChatQuickReplies(
                        replies: quickReplies,
                        onSelected: _sendMessage,
                      ),
              ),
              if (canCompose)
                ChatInputBar(onSend: _sendMessage)
              else if (conversation.kind == ConversationKind.buySell)
                ChatReadOnlyNotice(
                  message: conversation.blockedByMe
                      ? 'You blocked this person.'
                      : 'You can no longer send messages here.',
                  actionLabel: conversation.blockedByMe
                      ? 'Blocked users'
                      : null,
                  onAction: conversation.blockedByMe
                      ? () => context.push(AppRoutes.blockedUsers)
                      : null,
                )
              else if (!conversation.allowsReply)
                ChatReadOnlyNotice(
                  message: _readOnlyMessage(conversation.kind),
                  actionLabel: conversation.orderId == null
                      ? null
                      : _readOnlyActionLabel(conversation.kind),
                  onAction: _readOnlyAction(context, conversation),
                ),
            ],
          ),
        ),
      ),
    );
  }

  VoidCallback? _headerInfoAction(
    BuildContext context,
    Conversation conversation,
  ) {
    final orderId = conversation.orderId;
    if (orderId != null && orderId.isNotEmpty) {
      return () => openOrderTrack(context, orderId);
    }
    if (conversation.shopId != null ||
        conversation.kind == ConversationKind.buySell) {
      return null;
    }
    return () {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Conversation details')));
    };
  }

  String _readOnlyMessage(ConversationKind kind) {
    return switch (kind) {
      ConversationKind.orderUpdate =>
        'Automated order updates. Replies are not available for this thread.',
      ConversationKind.seller => '',
      ConversationKind.support => '',
      ConversationKind.buySell => '',
    };
  }

  String? _readOnlyActionLabel(ConversationKind kind) {
    return switch (kind) {
      ConversationKind.orderUpdate => 'Track order',
      _ => null,
    };
  }

  VoidCallback? _readOnlyAction(
    BuildContext context,
    Conversation conversation,
  ) {
    final orderId = conversation.orderId;
    if (conversation.kind != ConversationKind.orderUpdate ||
        orderId == null ||
        orderId.isEmpty) {
      return null;
    }
    return () => openOrderTrack(context, orderId);
  }
}

/// Suggested openers for a conversation, each with a matching icon.
List<(IconData, String)> chatQuickRepliesFor(Conversation conversation) {
  return switch (conversation.kind) {
    ConversationKind.seller => const [
      (LucideIcons.package, 'Is this item available?'),
      (LucideIcons.clock, 'What are your store timings?'),
      (LucideIcons.tag, 'Can I get a better price?'),
    ],
    ConversationKind.support => const [
      (LucideIcons.shoppingBag, 'I need help with my order'),
      (LucideIcons.receipt, 'How do refunds work?'),
    ],
    ConversationKind.orderUpdate => const [],
    ConversationKind.buySell =>
      conversation.listing == null || conversation.listing!.isMine
          ? const []
          : const [
              (LucideIcons.package, 'Is this available?'),
              (LucideIcons.tag, 'Best price?'),
              (LucideIcons.mapPin, 'Where can we meet?'),
            ],
  };
}

/// One-tap openers above the input. Scrolls sideways on narrow phones.
class ChatQuickReplies extends StatelessWidget {
  const ChatQuickReplies({
    super.key,
    required this.replies,
    required this.onSelected,
  });

  final List<(IconData, String)> replies;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    if (replies.isEmpty) return const SizedBox(width: double.infinity);
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final height = scaler.scale(r.sp(11.5)) * 1.3 * 2 + r.rh(22);
    final chipWidth =
        ((MediaQuery.sizeOf(context).width - r.rw(24) - r.rw(16)) / 3)
            .clamp(r.rw(112), r.rw(150))
            .toDouble();

    return SizedBox(
      height: height + r.rh(16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(8), r.rw(12), r.rh(8)),
        physics: const BouncingScrollPhysics(),
        itemCount: replies.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final (icon, text) = replies[index];
          return Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              onTap: () => onSelected(text),
              borderRadius: BorderRadius.circular(r.radiusLg),
              child: Container(
                width: chipWidth,
                padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
                child: Row(
                  children: [
                    Icon(icon, size: r.sp(16), color: AppColors.brandOrange),
                    HGapPx(5),
                    Expanded(
                      child: Text(
                        text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w500,
                          color: AppColors.navy,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// First visit to a thread: illustration and a short prompt.
class ChatEmptyThreadState extends StatelessWidget {
  const ChatEmptyThreadState({super.key, required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isSeller = conversation.kind == ConversationKind.seller;

    return Center(
      child: SingleChildScrollView(
        padding: r.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: r.rw(220),
              height: r.rw(180),
              child: isSeller
                  ? Image.asset(
                      'assets/images/home/chat_shopfront.png',
                      fit: BoxFit.contain,
                      cacheWidth:
                          (r.rw(220) * MediaQuery.devicePixelRatioOf(context))
                              .round(),
                    )
                  : Icon(
                      LucideIcons.messageCircle,
                      size: r.sp(48),
                      color: AppColors.navy,
                    ),
            ),
            VGapPx(16),
            Text(
              'Chat with ${conversation.title}',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(19),
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            VGapPx(8),
            Text(
              isSeller
                  ? 'Ask about items, timings or prices.'
                  : 'Send a message to begin the conversation.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
