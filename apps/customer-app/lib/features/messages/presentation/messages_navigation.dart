import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../data/messages_mock_data.dart';

void openMessages(BuildContext context) {
  context.push(AppRoutes.messages);
}

void openChat(BuildContext context, String conversationId) {
  context.push(AppRoutes.chatPath(conversationId));
}

void openShopChat(BuildContext context, String shopId) {
  final conversationId = MessagesMockData.conversations
      .where((conversation) => conversation.shopId == shopId)
      .map((conversation) => conversation.id)
      .firstOrNull;

  openChat(context, conversationId ?? shopId);
}

void openSellerChat(BuildContext context, String sellerName) {
  openShopChat(context, MessagesMockData.shopIdForSellerName(sellerName));
}

void openOrderChat(BuildContext context, String orderId) {
  final conversationId = switch (orderId) {
    'order-ac' => 'order-update',
    _ => 'order-update',
  };
  openChat(context, conversationId);
}
