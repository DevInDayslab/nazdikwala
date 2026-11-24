import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/app_back.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../orders/presentation/order_track_navigation.dart';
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
    if (!isShopChatPlaceholderId(widget.conversationId)) {
      ref
          .read(messagesProvider.notifier)
          .markConversationReadLocally(widget.conversationId);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeThread());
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
    ref
        .read(messagesProvider.notifier)
        .sendMessage(_activeConversationId, text);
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ChatHeader(
              conversation: conversation,
              onBack: () => popOrGoHome(context),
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
              onMore:
                  conversation.shopId == null ||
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
            Expanded(
              child: loadingMessages
                  ? const SkeletonChatBody()
                  : messages.isEmpty
                  ? ChatEmptyThreadState(
                      conversation: conversation,
                      onQuickReply: canCompose ? _sendMessage : null,
                    )
                  : ChatMessageList(
                      messages: messages,
                      scrollToBottomToken: _scrollToken,
                    ),
            ),
            if (canCompose)
              ChatInputBar(onSend: _sendMessage)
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
    if (conversation.shopId != null) {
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

class ChatEmptyThreadState extends StatelessWidget {
  const ChatEmptyThreadState({
    super.key,
    required this.conversation,
    this.onQuickReply,
  });

  final Conversation conversation;
  final ValueChanged<String>? onQuickReply;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final quickReplies = conversation.kind == ConversationKind.seller
        ? const [
            'Is this item available?',
            'What are your store timings?',
            'Can I get a better price?',
          ]
        : const ['I need help with my order', 'How do refunds work?'];

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.rw(72),
              height: r.rw(72),
              decoration: BoxDecoration(
                color: AppColors.homeNavActive.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.messageCircle,
                size: r.sp(30),
                color: AppColors.homeNavActive,
              ),
            ),
            VGapPx(16),
            Text(
              'Start chatting with ${conversation.title}',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(8),
            Text(
              'Send a message to begin the conversation.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
            if (onQuickReply != null) ...[
              VGapPx(20),
              Wrap(
                spacing: r.rw(8),
                runSpacing: r.rh(8),
                alignment: WrapAlignment.center,
                children: quickReplies.map((reply) {
                  return ActionChip(
                    label: Text(
                      reply,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.85),
                    ),
                    onPressed: () => onQuickReply!(reply),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
