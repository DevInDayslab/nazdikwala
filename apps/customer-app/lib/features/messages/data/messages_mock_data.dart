import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'messages_models.dart';

abstract final class MessagesMockData {
  static final _today = DateTime(2026, 8, 17, 10, 2);

  static const conversations = [
    Conversation(
      id: 'order-update',
      title: 'Order Update',
      lastMessagePreview: 'Order out for delivery!',
      timeLabel: '2m',
      kind: ConversationKind.orderUpdate,
      avatarColor: Color(0xFFFFF7ED),
      avatarIcon: LucideIcons.truck,
      iconColor: Color(0xFFF26522),
      isRead: false,
    ),
    Conversation(
      id: 'restock-alert',
      title: 'Restock Alert',
      lastMessagePreview: 'Crocin available at Apollo',
      timeLabel: '1h',
      kind: ConversationKind.restockAlert,
      avatarColor: Color(0xFFECFDF5),
      avatarIcon: LucideIcons.plus,
      iconColor: Color(0xFF16A34A),
    ),
    Conversation(
      id: 'shiv-electronics',
      title: 'Shiv Electronics',
      lastMessagePreview: 'Sure, I\'ll keep it ready for pickup',
      timeLabel: '3h',
      kind: ConversationKind.seller,
      shopId: 'shiv-electronics',
      replyTimeLabel: 'Typically replies in 5 mins',
      imageUrl:
          'https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=200&q=80',
    ),
    Conversation(
      id: 'support',
      title: 'Support',
      lastMessagePreview: 'Your issue has been resolved',
      timeLabel: '1d',
      kind: ConversationKind.support,
      avatarColor: Color(0xFFF5F3FF),
      avatarIcon: LucideIcons.circleHelp,
      iconColor: Color(0xFF7C3AED),
      replyTimeLabel: 'Typically replies in 15 mins',
    ),
  ];

  static final initialThreads = <String, List<ChatMessage>>{
    'order-update': [
      ChatMessage(
        id: 'ou-1',
        sender: MessageSender.system,
        text: 'Your order NZ48213 is out for delivery.',
        timestamp: _today.subtract(const Duration(minutes: 8)),
      ),
      ChatMessage(
        id: 'ou-2',
        sender: MessageSender.system,
        text: 'Amit Kumar is on the way with your O General 2 Ton Split AC.',
        timestamp: _today.subtract(const Duration(minutes: 3)),
      ),
      ChatMessage(
        id: 'ou-3',
        sender: MessageSender.system,
        text: 'Order out for delivery!',
        timestamp: _today.subtract(const Duration(minutes: 2)),
      ),
    ],
    'restock-alert': [
      ChatMessage(
        id: 'ra-1',
        sender: MessageSender.system,
        text: 'Crocin is back in stock at Apollo Pharmacy, 450 m away.',
        timestamp: _today.subtract(const Duration(hours: 1)),
      ),
      ChatMessage(
        id: 'ra-2',
        sender: MessageSender.system,
        text: 'Crocin available at Apollo',
        timestamp: _today.subtract(const Duration(hours: 1)),
      ),
    ],
    'shiv-electronics': [
      ChatMessage(
        id: 'se-1',
        sender: MessageSender.customer,
        text: 'Hi, is the O General 2 Ton Split AC still available?',
        timestamp: _today,
      ),
      ChatMessage(
        id: 'se-2',
        sender: MessageSender.seller,
        text: 'Yes, in stock! Free installation included this week.',
        timestamp: _today.add(const Duration(minutes: 3)),
        isRead: true,
      ),
      ChatMessage(
        id: 'se-3',
        sender: MessageSender.customer,
        text: 'Great, can I pick it up this evening?',
        timestamp: _today.add(const Duration(minutes: 4)),
      ),
      ChatMessage(
        id: 'se-4',
        sender: MessageSender.seller,
        text: 'Sure, I\'ll keep it ready for pickup ✓',
        timestamp: _today.add(const Duration(minutes: 4)),
        isRead: true,
      ),
    ],
    'support': [
      ChatMessage(
        id: 'sp-1',
        sender: MessageSender.customer,
        text: 'I was charged twice for my last order.',
        timestamp: _today.subtract(const Duration(days: 1, hours: 2)),
      ),
      ChatMessage(
        id: 'sp-2',
        sender: MessageSender.seller,
        text: 'We\'ve reviewed your payment and initiated a refund.',
        timestamp: _today.subtract(const Duration(days: 1, hours: 1)),
        isRead: true,
      ),
      ChatMessage(
        id: 'sp-3',
        sender: MessageSender.seller,
        text: 'Your issue has been resolved',
        timestamp: _today.subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ],
  };

  static String shopIdForSellerName(String sellerName) {
    return switch (sellerName) {
      'Shiv Electronics' => 'shiv-electronics',
      'Fresh Mart' => 'fresh-mart',
      'Ravi Electronics' => 'ravi-electronics',
      _ => 'shiv-electronics',
    };
  }
}
