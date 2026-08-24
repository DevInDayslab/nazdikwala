import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../application/messages_provider.dart';
import '../data/messages_mock_data.dart';

void openMessages(BuildContext context) {
  context.push(AppRoutes.messages);
}

void openChat(BuildContext context, String conversationId) {
  context.push(AppRoutes.chatPath(conversationId));
}

Future<void> openShopChat(BuildContext context, String shopId) async {
  if (!AppConfig.useApi) {
    final conversationId = MessagesMockData.conversations
        .where((conversation) => conversation.shopId == shopId)
        .map((conversation) => conversation.id)
        .firstOrNull;

    openChat(context, conversationId ?? shopId);
    return;
  }

  try {
    final container = ProviderScope.containerOf(context);
    final conversationId = await container
        .read(messagesProvider.notifier)
        .openShopConversation(shopId);
    if (!context.mounted) return;
    openChat(context, conversationId);
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open chat: $error')),
    );
  }
}

void openSellerChat(BuildContext context, String sellerName) {
  openShopChat(context, MessagesMockData.shopIdForSellerName(sellerName));
}

Future<void> openOrderChat(
  BuildContext context,
  String orderId, {
  String? vendorId,
}) async {
  if (!AppConfig.useApi) {
    final conversationId = switch (orderId) {
      'order-ac' => 'order-update',
      _ => 'order-update',
    };
    openChat(context, conversationId);
    return;
  }

  try {
    final container = ProviderScope.containerOf(context);
    final conversationId = await container
        .read(messagesProvider.notifier)
        .openOrderConversation(vendorId: vendorId, orderId: orderId);
    if (!context.mounted) return;
    openChat(context, conversationId);
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open chat: $error')),
    );
  }
}
