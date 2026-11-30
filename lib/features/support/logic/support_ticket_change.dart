import '../data/models/support_ticket.dart';

/// Ilovaning o'zidagi o'zgarish: murojaat yangilandi ([ticket]) va/yoki
/// ochiq suhbatda ko'rildi ([read]).
class SupportTicketChange {
  const SupportTicketChange({required this.id, this.ticket, this.read = false, this.readUpTo});

  final String id;

  /// Murojaatning yangi holati (null — faqat "ko'rildi" belgisi).
  final SupportTicket? ticket;

  /// Suhbat ochildi va ko'rildi: ro'yxatda o'qilmaganlar 0 (web `clearUnread`).
  final bool read;

  /// Ko'rilgan eng so'nggi faollik — server vaqti (qurilma soati emas).
  final DateTime? readUpTo;
}
