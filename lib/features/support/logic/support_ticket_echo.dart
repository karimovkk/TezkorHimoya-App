import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/support_ticket.dart';
import 'support_ticket_change.dart';

/// Bir murojaat ilovaning o'zida o'zgardi (yaratildi, xabar yuborildi,
/// qayta ochildi) yoki ochiq suhbatda ko'rildi. Ro'yxat
/// (`supportTicketsProvider`) uni tinglaydi va tarmoqqa chiqmasdan
/// yangilaydi — ro'yxatga qaytganda yangi holat darhol ko'rinadi.
final supportTicketEchoProvider =
    NotifierProvider.autoDispose<SupportTicketEcho, SupportTicketChange?>(SupportTicketEcho.new);

class SupportTicketEcho extends Notifier<SupportTicketChange?> {
  @override
  SupportTicketChange? build() => null;

  /// Murojaat yaratildi yoki o'zgardi.
  void emit(SupportTicket ticket) {
    if (ticket.id.isNotEmpty) state = SupportTicketChange(id: ticket.id, ticket: ticket);
  }

  /// Suhbat ochiq va serverdan o'qildi: [upTo] gacha hammasi ko'rilgan.
  /// [ticket] — o'sha javobdagi holat (bo'lsa).
  void seen(String id, {SupportTicket? ticket, DateTime? upTo}) {
    if (id.isNotEmpty) state = SupportTicketChange(id: id, ticket: ticket, read: true, readUpTo: upTo);
  }
}
