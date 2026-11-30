import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Bildirishnoma bo'limi. "Hammasi" — bo'lim emas, ko'rinish (null).
/// Web: `lib/notifications.ts` (`NOTIF_CATEGORIES`, `categoryOf`).
///
/// [hidden] — bu nashrda ko'rsatilmaydigan bildirishnomalar (backendning ikki
/// bo'limi: hisob-kitob va aksiyalar): ro'yxatda, filtrda va sonlarda yo'q.
enum NotificationCategory {
  orders,
  chat,
  documents,
  system,
  hidden;

  /// Backend nomi (`?category=`). [hidden] bo'yicha so'rov yuborilmaydi.
  String get wire => name;

  /// Backend bo'lim nomlari.
  static const _wires = {
    'orders': orders,
    'payments': hidden,
    'chat': chat,
    'documents': documents,
    'system': system,
    'marketing': hidden,
  };

  /// Sonlar javobidagi bo'lim kalitlari.
  static Iterable<String> get wireNames => _wires.keys;

  static NotificationCategory? fromWire(String v) => _wires[v.trim().toLowerCase()];
}

/// Inbox `kind` sifatida keladigan kanal nomlari.
const notificationChannels = {'in_app', 'push', 'telegram', 'email', 'sms', 'secure_chat', 'meeting_invite'};

bool isNotificationChannel(String v) => notificationChannels.contains(v);

/// Backend hodisa nomlari → ilovadagi neytral nomlar (xizmat so'rovi va advokatga yangi ish).
const _eventAliases = {
  'marketplace_purchase_requested': 'marketplace_request_sent',
  'marketplace_purchase_approved': 'marketplace_request_approved',
  'marketplace_purchase_rejected': 'marketplace_request_rejected',
  'marketplace_order_paid': 'marketplace_order_new',
};

/// Ilovadagi hodisa nomi ([_eventAliases]; boshqasi — o'zi).
String notificationEventOf(String raw) => _eventAliases[raw] ?? raw;

const _eventCategory = <String, NotificationCategory>{
  'order_created': NotificationCategory.orders,
  'order_assigned': NotificationCategory.orders,
  'order_accepted': NotificationCategory.orders,
  'order_declined': NotificationCategory.orders,
  'order_status_changed': NotificationCategory.orders,
  'sos_request': NotificationCategory.orders,
  'payment_paid': NotificationCategory.hidden,
  'order_payment_updated': NotificationCategory.hidden,
  'milestone_paid': NotificationCategory.hidden,
  'milestone_released': NotificationCategory.hidden,
  'document_payment_created': NotificationCategory.hidden,
  'document_request_created': NotificationCategory.documents,
  'document_request_file_ready': NotificationCategory.documents,
  'document_constructor_continue_prompt': NotificationCategory.documents,
  'contract_signature_otp': NotificationCategory.documents,
  'secure_chat_message': NotificationCategory.chat,
  'meeting_invite': NotificationCategory.chat,
  'upsell_redeemed': NotificationCategory.hidden,
  'seller_register_approved': NotificationCategory.system,
  'seller_register_rejected': NotificationCategory.system,
  'marketplace_request_sent': NotificationCategory.orders,
  'marketplace_request_approved': NotificationCategory.orders,
  'marketplace_order_new': NotificationCategory.orders,
  'marketplace_request_rejected': NotificationCategory.orders,
};

final _eventRules = <(RegExp, NotificationCategory)>[
  // Hisob-kitob haqidagi har qanday hodisa (buyurtma, marketplace va boshqalar ichida ham) — ko'rsatilmaydi.
  (RegExp(r'payment|payout|_paid|refund|invoice|commission|subscription|receipt'), NotificationCategory.hidden),
  (RegExp(r'^marketplace[._]cancellation_review'), NotificationCategory.orders),
  (RegExp(r'^(order|sos|milestone_(created|updated|approved|rejected))'), NotificationCategory.orders),
  (
    RegExp(r'^(payment|payout|invoice|refund|subscription|milestone|upsell_paid|gift_paid|plan|tariff|trial|balance)'),
    NotificationCategory.hidden,
  ),
  (RegExp(r'^(secure_chat|chat|message|call|meeting|video|voice)'), NotificationCategory.chat),
  // `workspace*` — advokatning fayl maydoni va "Mijozdan hujjat so'rash" (2026-11-21).
  (RegExp(r'^(document|contract|signature|workspace|file_)'), NotificationCategory.documents),
  (
    RegExp(r'^(upsell|promo|campaign|offer|gift|referral|bonus|discount|marketing|academy)'),
    NotificationCategory.hidden,
  ),
  (
    RegExp(
      r'^(register|seller_register|identity|security|account|password|2fa|two_factor|login|session|consent|system)',
    ),
    NotificationCategory.system,
  ),
];

/// Hodisasiz qatorlar (admin yuborgan, eski) uchun sarlavha bo'yicha taxmin.
final _titleRules = <(RegExp, NotificationCategory)>[
  (RegExp(r'buyurtma|заказ|order|sos|bosqich|milestone', caseSensitive: false), NotificationCategory.orders),
  (
    RegExp(
      r"to['‘’ʼ]?lov|оплат|платеж|платёж|payment|obuna|подписк|subscription|chek|чек|receipt|invoice|hisob|tarif|тариф",
      caseSensitive: false,
    ),
    NotificationCategory.hidden,
  ),
  (
    RegExp(
      r"xabar|сообщени|message|chat|чат|qo['‘’ʼ]?ng['‘’ʼ]?iroq|звонок|звонк|\bcall\b|uchrashuv|встреч|meeting|video|видео",
      caseSensitive: false,
    ),
    NotificationCategory.chat,
  ),
  (
    RegExp(r'hujjat|документ|document|shartnoma|договор|contract|imzo|подпис|sign', caseSensitive: false),
    NotificationCategory.documents,
  ),
  (
    RegExp(
      r"taklif|предложен|offer|aksiya|акци|promo|chegirma|скидк|discount|sovg['‘’ʼ]?a|подар|gift|referal|referral|реферал|bonus|бонус",
      caseSensitive: false,
    ),
    NotificationCategory.hidden,
  ),
];

final _calendarCall = RegExp(r'call|meeting|video|uchrashuv|qo.?ng.?iroq|встреч|звон', caseSensitive: false);

/// Qator bo'limi: avval hodisa nomi, keyin yetkazish kanali (secure_chat /
/// meeting_invite → chat), keyin sarlavha so'zlari, bo'lmasa `system`.
NotificationCategory categoryOf(String event, List<String> channels, String title, Map<String, dynamic> data) {
  final ev = event.trim().toLowerCase();
  // Hodisasiz qatorning aniq bo'limi (admin yuborganida `data.category`).
  final explicit = ev.isEmpty ? NotificationCategory.fromWire(str(data['category'])) : null;
  if (explicit != null) return explicit;
  if (ev.isNotEmpty) {
    final exact = _eventCategory[ev];
    if (exact != null) return exact;
    if (ev.startsWith('calendar_event')) {
      return _calendarCall.hasMatch(str(data['type'])) ? NotificationCategory.chat : NotificationCategory.system;
    }
    for (final (re, cat) in _eventRules) {
      if (re.hasMatch(ev)) return cat;
    }
  }
  if (channels.map((c) => c.trim().toLowerCase()).any((c) => c == 'secure_chat' || c == 'meeting_invite')) {
    return NotificationCategory.chat;
  }
  final t = title.trim();
  if (t.isNotEmpty) {
    for (final (re, cat) in _titleRules) {
      if (re.hasMatch(t)) return cat;
    }
  }
  return NotificationCategory.system;
}
