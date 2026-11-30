import 'support_message.dart';
import 'support_message_cursor.dart';
import 'support_ticket.dart';

/// Oxirgi (yoki eskiroq) xabarlar: vaqt bo'yicha o'sish tartibida.
class SupportMessageChunk {
  const SupportMessageChunk({required this.items, required this.cursor, this.ticket});

  final List<SupportMessage> items;
  final SupportMessageCursor cursor;

  /// Javob ichidagi murojaat (`ticket`), bo'lsa.
  final SupportTicket? ticket;
}
