import '../data/messages_models.dart';

enum OutgoingMessageReceipt {
  sending,
  delivered,
  seen,
}

abstract final class MessagesFormatters {
  /// Parses API ISO-8601 timestamps (often UTC with `Z`) into local [DateTime].
  static DateTime? parseApiTimestamp(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    return parsed?.toLocal();
  }

  /// Inbox list relative labels (aligned with API `timeLabel` formatting).
  static String relativeListTime(DateTime timestamp) {
    final local = timestamp.toLocal();
    final diffMs = DateTime.now().difference(local).inMilliseconds;
    final diffMinutes = diffMs ~/ 60000;
    if (diffMinutes < 1) return 'now';
    if (diffMinutes < 60) return '${diffMinutes}m';
    final diffHours = diffMinutes ~/ 60;
    if (diffHours < 24) return '${diffHours}h';
    final diffDays = diffHours ~/ 24;
    if (diffDays < 7) return '${diffDays}d';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${local.day} ${months[local.month - 1]}';
  }

  static String bubbleTimeLabel(DateTime timestamp) {
    final local = timestamp.toLocal();
    final hour = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$hour12:$minute $period';
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String dayDividerLabel(DateTime timestamp) {
    final local = timestamp.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(
      local.year,
      local.month,
      local.day,
    );

    if (messageDay == today) {
      return 'Today';
    }

    final yesterday = today.subtract(const Duration(days: 1));
    if (messageDay == yesterday) {
      return 'Yesterday';
    }

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${local.day} ${months[local.month - 1]}';
  }

  static bool shouldShowDayDivider(List<ChatMessage> messages, int index) {
    if (index == 0) {
      return true;
    }
    final current = messages[index];
    final previous = messages[index - 1];
    return !isSameDay(current.timestamp, previous.timestamp);
  }

  static bool isGroupedWithPrevious(
    ChatMessage? previous,
    ChatMessage current,
  ) {
    if (previous == null) return false;
    if (previous.sender != current.sender) return false;
    if (current.sender == MessageSender.system) return false;
    return current.timestamp.difference(previous.timestamp).inMinutes < 5;
  }

  static bool isGroupedWithNext(
    ChatMessage current,
    ChatMessage? next,
  ) {
    if (next == null) return false;
    if (current.sender != next.sender) return false;
    if (current.sender == MessageSender.system) return false;
    return next.timestamp.difference(current.timestamp).inMinutes < 5;
  }

  /// WhatsApp-style delivery ticks for outgoing customer messages.
  static OutgoingMessageReceipt outgoingReceipt(ChatMessage message) {
    if (message.id.startsWith('local-')) {
      return OutgoingMessageReceipt.sending;
    }
    if (message.isRead) {
      return OutgoingMessageReceipt.seen;
    }
    return OutgoingMessageReceipt.delivered;
  }
}
