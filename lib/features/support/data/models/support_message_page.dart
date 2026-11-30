import 'support_message.dart';
import 'support_ticket.dart';

/// `GET /support/tickets/{id}/messages` ning bitta sahifasi.
class SupportMessagePage {
  const SupportMessagePage({
    required this.items,
    required this.rawCount,
    required this.total,
    required this.hasMore,
    required this.ascending,
    this.ticket,
  });

  /// Ko'rsatiladigan xabarlar (bo'shlari tashlangan), server tartibida.
  final List<SupportMessage> items;

  /// Serverdan kelgan xom qatorlar soni (offset uchun).
  final int rawCount;

  /// `total` (kelmasa null).
  final int? total;
  final bool hasMore;

  /// Server o'sish tartibida qaytardi (`order=desc` e'tiborsiz qolgan).
  final bool ascending;

  /// Javob ichidagi murojaat (`ticket`), bo'lsa.
  final SupportTicket? ticket;
}
