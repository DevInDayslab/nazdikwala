import 'package:flutter/material.dart';

import '../../../core/constants/customer_preview_photos.dart';
import '../../../core/theme/app_colors.dart';

/// Inbox row for Customer Chats & Alerts.
///
/// Local preview state until messaging / alert APIs are wired.
class MessageThread {
  const MessageThread({
    required this.id,
    required this.title,
    required this.preview,
    required this.timeLabel,
    required this.kind,
    this.customerUserId,
    this.initials,
    this.photoUrl,
    this.isUnread = false,
    this.unreadCount = 0,
    this.isOnline = false,
    this.isArchived = false,
    this.tag,
  });

  final String id;
  final String title;
  final String preview;
  final String timeLabel;
  final MessageThreadKind kind;
  final String? customerUserId;
  final String? initials;
  final String? photoUrl;
  final bool isUnread;
  final int unreadCount;
  final bool isOnline;
  final bool isArchived;
  final MessageThreadTag? tag;

  bool get isOrderRelated =>
      tag?.kind == MessageThreadTagKind.order ||
      tag?.kind == MessageThreadTagKind.payment;
}

enum MessageThreadKind { systemAlert, customerChat }

enum MessageThreadTagKind { order, inquiry, inventory, payment }

class MessageThreadTag {
  const MessageThreadTag({required this.label, required this.kind});

  final String label;
  final MessageThreadTagKind kind;

  Color get foreground => switch (kind) {
    MessageThreadTagKind.order => AppColors.brandOrange,
    MessageThreadTagKind.inquiry => const Color(0xFF2563EB),
    MessageThreadTagKind.inventory => const Color(0xFF2563EB),
    MessageThreadTagKind.payment => const Color(0xFF16A34A),
  };

  Color get background => switch (kind) {
    MessageThreadTagKind.order => const Color(0xFFFFF1E8),
    MessageThreadTagKind.inquiry => const Color(0xFFEFF6FF),
    MessageThreadTagKind.inventory => const Color(0xFFEFF6FF),
    MessageThreadTagKind.payment => const Color(0xFFECFDF5),
  };
}

enum MessagesInboxFilter { all, unread, alerts, orders, archive }

/// Preview inbox matching the Customer Chats & Alerts design mock.
abstract final class MessageThreadPreviewData {
  static const threads = <MessageThread>[
    MessageThread(
      id: 'system-ad-ended',
      title: 'Nazdikwala System',
      preview: 'Your ad campaign ended',
      timeLabel: '2h ago',
      kind: MessageThreadKind.systemAlert,
    ),
    MessageThread(
      id: 'rahul',
      title: 'Rahul Sharma',
      preview: 'Can you deliver by 7pm?',
      timeLabel: '14m',
      kind: MessageThreadKind.customerChat,
      initials: 'RS',
      photoUrl: CustomerPreviewPhotos.rahul,
      isUnread: true,
      unreadCount: 1,
      isOnline: true,
      tag: MessageThreadTag(
        label: 'Order #1025',
        kind: MessageThreadTagKind.order,
      ),
    ),
    MessageThread(
      id: 'priya',
      title: 'Priya Nair',
      preview: 'Thanks for the quick delivery!',
      timeLabel: '1d',
      kind: MessageThreadKind.customerChat,
      initials: 'PN',
      photoUrl: CustomerPreviewPhotos.priya,
      unreadCount: 1,
      isOnline: true,
    ),
    MessageThread(
      id: 'aman',
      title: 'Aman Verma',
      preview: 'Is AC Gas Refill available today?',
      timeLabel: '2d',
      kind: MessageThreadKind.customerChat,
      initials: 'AV',
      photoUrl: CustomerPreviewPhotos.aman,
      isOnline: true,
      tag: MessageThreadTag(
        label: 'Inquiry',
        kind: MessageThreadTagKind.inquiry,
      ),
    ),
    MessageThread(
      id: 'sneha',
      title: 'Sneha Verma',
      preview: 'Please confirm my order #1028',
      timeLabel: '3d',
      kind: MessageThreadKind.customerChat,
      initials: 'SV',
      photoUrl: CustomerPreviewPhotos.sneha,
      tag: MessageThreadTag(label: 'Order', kind: MessageThreadTagKind.payment),
    ),
    MessageThread(
      id: 'suresh',
      title: 'Suresh Kumar',
      preview: 'When will the new stock arrive?',
      timeLabel: '3d',
      kind: MessageThreadKind.customerChat,
      initials: 'SK',
      tag: MessageThreadTag(
        label: 'Inventory',
        kind: MessageThreadTagKind.inventory,
      ),
    ),
    MessageThread(
      id: 'vikas',
      title: 'Vikas Patel',
      preview: 'Payment received for Order #1024',
      timeLabel: '5d',
      kind: MessageThreadKind.customerChat,
      initials: 'VP',
      photoUrl: CustomerPreviewPhotos.vikram,
      isOnline: true,
      tag: MessageThreadTag(
        label: 'Payment',
        kind: MessageThreadTagKind.payment,
      ),
    ),
  ];
}
