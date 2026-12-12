import '../../../core/constants/customer_preview_photos.dart';
import 'message_thread.dart';

enum VendorChatSender { customer, vendor, system }

/// One bubble / system notice in a vendor ↔ customer conversation.
class VendorChatMessage {
  const VendorChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timeLabel,
    this.isRead = false,
    this.mediaUrl,
  });

  final String id;
  final VendorChatSender sender;
  final String text;
  final String timeLabel;
  final bool isRead;
  final String? mediaUrl;
}

/// Order strip pinned above the chat thread.
class VendorConversationOrderContext {
  const VendorConversationOrderContext({
    required this.orderNumber,
    required this.itemCount,
    required this.totalLabel,
    required this.statusLabel,
  });

  final String orderNumber;
  final int itemCount;
  final String totalLabel;
  final String statusLabel;

  String get itemsLabel => itemCount == 1 ? '1 item' : '$itemCount items';

  String get titleLabel => 'Order $orderNumber · $itemsLabel';

  String get metaLabel => '$totalLabel · $statusLabel';
}

/// Full conversation opened from the messages inbox or an order action.
class VendorConversation {
  const VendorConversation({
    required this.threadId,
    required this.customerName,
    required this.initials,
    required this.headerSubtitle,
    required this.messages,
    this.photoUrl,
    this.phoneE164,
    this.order,
    this.orderId,
    this.quickReplies = const ['On the way', 'Out of stock', 'Thanks!'],
  });

  final String threadId;
  final String? orderId;
  final String customerName;
  final String initials;
  final String? photoUrl;
  final String headerSubtitle;
  final String? phoneE164;
  final VendorConversationOrderContext? order;
  final List<VendorChatMessage> messages;
  final List<String> quickReplies;

  String get firstName {
    final parts = customerName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? 'customer' : parts.first;
  }

  VendorConversation copyWith({List<VendorChatMessage>? messages}) {
    return VendorConversation(
      threadId: threadId,
      customerName: customerName,
      initials: initials,
      photoUrl: photoUrl,
      headerSubtitle: headerSubtitle,
      phoneE164: phoneE164,
      order: order,
      orderId: orderId,
      messages: messages ?? this.messages,
      quickReplies: quickReplies,
    );
  }

  /// Header-only conversation for opening a thread before messages load.
  static VendorConversation fromInboxThread(MessageThread thread) {
    final tag = thread.tag;
    return VendorConversation(
      threadId: thread.id,
      customerName: thread.title,
      initials: thread.initials ?? '?',
      photoUrl: thread.photoUrl,
      headerSubtitle: tag?.label ?? 'Customer chat',
      messages: const [],
      order: tag == null || tag.kind != MessageThreadTagKind.order
          ? null
          : VendorConversationOrderContext(
              orderNumber: tag.label.replaceFirst('Order ', ''),
              itemCount: 1,
              totalLabel: '',
              statusLabel: '',
            ),
    );
  }
}

/// Local preview conversations until messaging APIs are wired.
abstract final class VendorConversationPreviewData {
  static VendorConversation? byThreadId(String threadId) {
    return switch (threadId) {
      'rahul' => rahul,
      'priya' => priya,
      'aman' => aman,
      'sneha' => sneha,
      _ => null,
    };
  }

  static VendorConversation fromThread(MessageThread thread) {
    return byThreadId(thread.id) ??
        VendorConversation(
          threadId: thread.id,
          customerName: thread.title,
          initials: thread.initials ?? '?',
          photoUrl: thread.photoUrl,
          headerSubtitle: 'Customer chat',
          messages: [
            VendorChatMessage(
              id: '${thread.id}-preview',
              sender: VendorChatSender.customer,
              text: thread.preview,
              timeLabel: thread.timeLabel,
            ),
          ],
        );
  }

  static const rahul = VendorConversation(
    threadId: 'rahul',
    customerName: 'Rahul Sharma',
    initials: 'RS',
    photoUrl: CustomerPreviewPhotos.rahul,
    headerSubtitle: 'Order #1032 · 1.2 km away',
    phoneE164: '+919812344556',
    order: VendorConversationOrderContext(
      orderNumber: '#1032',
      itemCount: 2,
      totalLabel: '₹450',
      statusLabel: 'Preparing',
    ),
    messages: [
      VendorChatMessage(
        id: 'rahul-1',
        sender: VendorChatSender.customer,
        text: 'Can you deliver by 7pm?',
        timeLabel: '6:12 PM',
      ),
      VendorChatMessage(
        id: 'rahul-2',
        sender: VendorChatSender.vendor,
        text: 'Yes, packing it now. My rider will reach by 6:50.',
        timeLabel: '6:14 PM',
        isRead: true,
      ),
      VendorChatMessage(
        id: 'rahul-3',
        sender: VendorChatSender.customer,
        text: 'Perfect. I have paid on GPay.',
        timeLabel: '6:15 PM',
      ),
      VendorChatMessage(
        id: 'rahul-sys',
        sender: VendorChatSender.system,
        text:
            'Customer claimed payment. Confirm in your UPI app before dispatching.',
        timeLabel: '6:15 PM',
      ),
    ],
  );

  static const priya = VendorConversation(
    threadId: 'priya',
    customerName: 'Priya Nair',
    initials: 'PN',
    photoUrl: CustomerPreviewPhotos.priya,
    headerSubtitle: 'Order #1031 · 800 m away',
    phoneE164: '+919876543210',
    order: VendorConversationOrderContext(
      orderNumber: '#1031',
      itemCount: 4,
      totalLabel: '₹680',
      statusLabel: 'Preparing',
    ),
    messages: [
      VendorChatMessage(
        id: 'priya-1',
        sender: VendorChatSender.customer,
        text: 'Thanks for the quick delivery!',
        timeLabel: 'Yesterday',
      ),
    ],
  );

  static const aman = VendorConversation(
    threadId: 'aman',
    customerName: 'Aman Verma',
    initials: 'AV',
    photoUrl: CustomerPreviewPhotos.aman,
    headerSubtitle: 'Enquiry · nearby',
    phoneE164: '+919811122233',
    messages: [
      VendorChatMessage(
        id: 'aman-1',
        sender: VendorChatSender.customer,
        text: 'Is AC Gas Refill available today?',
        timeLabel: '2d',
      ),
    ],
    quickReplies: ['Yes, available', 'Fully booked', 'Call me'],
  );

  static const sneha = VendorConversation(
    threadId: 'sneha',
    customerName: 'Sneha Verma',
    initials: 'SV',
    photoUrl: CustomerPreviewPhotos.sneha,
    headerSubtitle: 'Order #1028 · 2.1 km away',
    phoneE164: '+919900112233',
    order: VendorConversationOrderContext(
      orderNumber: '#1028',
      itemCount: 3,
      totalLabel: '₹510',
      statusLabel: 'Delivered',
    ),
    messages: [
      VendorChatMessage(
        id: 'sneha-1',
        sender: VendorChatSender.customer,
        text: 'Please confirm my order #1028',
        timeLabel: '3d',
      ),
      VendorChatMessage(
        id: 'sneha-2',
        sender: VendorChatSender.vendor,
        text: 'Confirmed — packing your order now.',
        timeLabel: '3d',
        isRead: true,
      ),
    ],
  );
}
