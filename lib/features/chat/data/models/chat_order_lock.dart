import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Buyurtma xonasining qulfi (`GET /marketplace/me/orders/{id}`): chat
/// faqat o'qish uchunmi va qo'ng'iroq mumkinmi. Yakunlangan buyurtmaning
/// chatiga yozilmaydi — xona ochilganda bilinadi, birinchi 409 da emas.
///
/// Web: `lockOfOrder`, `orderIn` va `normMarketOrder` ning qulf qismi
/// (lib/services/marketplace.ts, components/marketplace/order/lock.ts).
class ChatOrderLock {
  const ChatOrderLock({
    required this.chatReadOnly,
    required this.callsAllowed,
    this.callGate,
    this.callTypes = const [],
    this.serviceTitle = '',
    this.workId = '',
  });

  final bool chatReadOnly;
  final bool callsAllowed;

  /// Ruxsat etilgan qo'ng'iroq turlari (`allowed_call_types`: `audio`,
  /// `video`) — chat sarlavhasida faqat shular; bo'sh — ikkalasi (buyurtma
  /// sahifasi bilan bir qoida, `OrderCallFacts.allows`).
  final List<String> callTypes;

  /// Buyurtmaning qo'ng'iroq holati (rasmiylashtirish, `can_create_call` — web
  /// `callStateOf`): mijozga chatda qo'ng'iroq tugmasi faqat [CallGate.ok] da.
  /// null — noma'lum (eski chaqiruvlar, testlar).
  final CallGate? callGate;

  /// Xizmat nomi va ish raqami (`service_title`, `work_id` — buyurtmalar bilan bir qoida): suhbatdosh
  /// profilidagi "Buyurtma" qatori uchun.
  final String serviceTitle;
  final String workId;

  static const _done = {'completed', 'rated', 'done', 'closed'};
  static const _stopped = {'cancelled', 'canceled', 'declined', 'rejected', 'lost', 'refunded', 'refund_pending'};
  static const _callKinds = ['audio', 'video'];

  /// Javobdagi buyurtma: `order` ichida, javobning o'zi yoki `items`
  /// ro'yxatida (`orderIn`). Boshqa buyurtma qaytsa — null.
  static ChatOrderLock? fromResponse(Object? body, String orderId) {
    final d = dict(body);
    final order = dict(d['order']);
    final direct = order.isNotEmpty ? order : d;
    if (str(direct['id'] ?? direct['order_id']) == orderId) return ChatOrderLock.fromOrder(direct);
    for (final x in listOf(d['items'])) {
      final row = dict(x);
      if (str(row['id'] ?? row['order_id']) == orderId) return ChatOrderLock.fromOrder(row);
    }
    return null;
  }

  /// Aniq bayroq (`chat_read_only`, `calls_allowed`, `chat_state`, qo'ng'iroq
  /// turlari) ustun; bo'lmasa holatdan: yakunlangan — faqat o'qish,
  /// yakunlangan yoki to'xtatilgan — qo'ng'iroq yo'q.
  factory ChatOrderLock.fromOrder(Map<String, dynamic> d) {
    final details = dict(d['details']);
    final chatState = dict(d['chat'] ?? d['chat_state'] ?? details['chat_state']);
    final status = str(d['status']).toLowerCase();
    final done = _done.contains(status);
    final stopped = _stopped.contains(status);
    final readOnly = _firstBool([d['chat_read_only'], details['chat_read_only'], chatState['read_only']]);
    final callsDisabled = _firstBool([chatState['calls_disabled'], d['calls_disabled']]);
    final kinds = _kinds([
      d['allowed_call_types'],
      d['calls_allowed'],
      details['allowed_call_types'],
      details['calls_allowed'],
      chatState['allowed_call_types'],
      chatState['calls_allowed'],
    ]);
    final callsEnabled = _firstBool([d['calls_enabled'], details['calls_enabled'], chatState['calls_enabled']]);
    final calls = _firstBool([
      d['calls_allowed'],
      details['calls_allowed'],
      chatState['calls_allowed'],
      callsEnabled,
      kinds?.isNotEmpty,
      callsDisabled == null ? null : !callsDisabled,
    ]);
    return ChatOrderLock(
      chatReadOnly: readOnly ?? done,
      callsAllowed: calls ?? (!done && !stopped),
      callGate: OrderCallFacts.fromOrderJson(d).gate,
      callTypes: List.unmodifiable(kinds ?? const <String>[]),
      serviceTitle: str(d['service_title'] ?? details['service_title']).trim(),
      workId: str(d['work_id']).trim(),
    );
  }

  /// Birinchi haqiqiy bayroq (`firstBool`): faqat `true`/`false`, matn yoki son emas.
  static bool? _firstBool(List<Object?> values) {
    for (final v in values) {
      if (v is bool) return v;
    }
    return null;
  }

  /// Birinchi ro'yxatdagi ruxsat etilgan qo'ng'iroq turlari (`callKindsOf`).
  static List<String>? _kinds(List<Object?> values) {
    for (final v in values) {
      if (v is! List) continue;
      final kinds = v.map((x) => str(x).trim().toLowerCase()).toList();
      return _callKinds.where(kinds.contains).toList();
    }
    return null;
  }
}
