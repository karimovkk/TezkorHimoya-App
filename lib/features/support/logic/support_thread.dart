import '../data/models/support_message.dart';
import '../data/models/support_message_cursor.dart';
import '../data/models/support_ticket.dart';
import '../data/support_repository.dart';

/// Bitta murojaat: sarlavha ma'lumoti va yozishma (eski → yangi).
class SupportThread {
  const SupportThread({
    required this.ticket,
    required this.messages,
    required this.cursor,
    required this.meId,
    this.loadingOlder = false,
  });

  final SupportTicket ticket;

  /// Vaqt bo'yicha o'sish tartibida, id bo'yicha takrorsiz.
  final List<SupportMessage> messages;
  final SupportMessageCursor cursor;

  /// Joriy foydalanuvchi (o'z xabarlarini ajratish uchun).
  final String meId;
  final bool loadingOlder;

  bool get hasOlder => cursor.hasOlder;

  /// Ekrandagi eng so'nggi faollik (server vaqti): murojaat yoki oxirgi xabar.
  /// Ro'yxat shu paytgacha bo'lganini o'qilgan deb hisoblaydi.
  DateTime? get lastActivityAt {
    final at = ticket.activityAt;
    final last = messages.isEmpty ? null : messages.last.createdAt;
    if (last == null || (at != null && !last.isAfter(at))) return at;
    return last;
  }

  /// Murojaat meniki (egasi noma'lum bo'lsa ham shunday hisoblanadi — web kabi).
  bool get isOwner => ticket.clientUserId.isEmpty || meId.isEmpty || ticket.clientUserId == meId;

  /// Yozish mumkin: suhbat yakunlanmagan va meniki (web `canWrite && !closed`).
  bool get canWrite => !ticket.isClosed && isOwner;

  /// Qayta ochish mumkin: yakunlangan va meniki (web `canReopen`).
  bool get canReopen => ticket.isClosed && isOwner;

  bool isMine(SupportMessage m) => meId.isNotEmpty && m.senderUserId == meId;

  /// Operator ismi: murojaatda, bo'lmasa oxirgi operator xabaridan (web
  /// `operatorFromMsgs`).
  String get operatorName {
    if (ticket.operatorName.isNotEmpty) return ticket.operatorName;
    final owner = ticket.clientUserId.isNotEmpty ? ticket.clientUserId : meId;
    for (final m in messages.reversed) {
      if (m.senderUserId.isNotEmpty && m.senderUserId != owner && !m.isSystem && m.senderName.isNotEmpty) {
        return m.senderName;
      }
    }
    return '';
  }

  SupportThread copyWith({
    SupportTicket? ticket,
    List<SupportMessage>? messages,
    SupportMessageCursor? cursor,
    bool? loadingOlder,
  }) =>
      SupportThread(
        ticket: ticket ?? this.ticket,
        messages: messages ?? this.messages,
        cursor: cursor ?? this.cursor,
        meId: meId,
        loadingOlder: loadingOlder ?? this.loadingOlder,
      );
}

/// Ikki ro'yxatni birlashtiradi: id bo'yicha takrorsiz (yangisi ustun),
/// ko'rinmaydiganlari tashlanadi, vaqt bo'yicha saralanadi (web `merge`).
List<SupportMessage> mergeSupportMessages(List<SupportMessage> current, List<SupportMessage> next) {
  String key(SupportMessage m) => m.id.isNotEmpty
      ? m.id
      : 'local:${m.createdAt?.millisecondsSinceEpoch}|${m.senderUserId}|${m.content.hashCode}';
  final byKey = <String, SupportMessage>{};
  for (final m in [...current, ...next]) {
    if (m.isVisible) byKey[key(m)] = m;
  }
  return sortSupportMessages(byKey.values);
}
