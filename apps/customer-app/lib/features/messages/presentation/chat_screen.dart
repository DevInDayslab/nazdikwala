import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../application/messages_provider.dart';
import '../data/messages_models.dart';
import 'widgets/chat_header.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
  });

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(messagesProvider.notifier)
          .markConversationRead(widget.conversationId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(messagesProvider);
    final conversation = state.conversationById(widget.conversationId);
    final messages = state.messagesFor(widget.conversationId);

    if (conversation == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: Center(
          child: Text(
            'Conversation not found',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ChatHeader(
              conversation: conversation,
              onBack: () => context.pop(),
              onCall: conversation.kind == ConversationKind.seller
                  ? () {}
                  : null,
            ),
            Expanded(
              child: messages.isEmpty
                  ? _EmptyThreadState()
                  : ChatMessageList(messages: messages),
            ),
            if (conversation.allowsReply)
              ChatInputBar(
                onSend: (text) => ref
                    .read(messagesProvider.notifier)
                    .sendMessage(widget.conversationId, text),
              )
            else
              ChatReadOnlyNotice(
                message: _readOnlyMessage(conversation.kind),
              ),
          ],
        ),
      ),
    );
  }

  String _readOnlyMessage(ConversationKind kind) {
    return switch (kind) {
      ConversationKind.orderUpdate =>
        'This is an automated order update. Replies are not available.',
      ConversationKind.restockAlert =>
        'Restock alerts are automated. Tap a product to shop.',
      ConversationKind.seller => '',
      ConversationKind.support => '',
    };
  }
}

class _EmptyThreadState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'No messages yet. Start the conversation.',
        style: TextStyle(color: AppColors.textMuted),
      ),
    );
  }
}
