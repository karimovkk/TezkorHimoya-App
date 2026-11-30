import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokatning yangi ishlariga oid `/ws/users/me` hodisasi turi.
enum NewOrderEvent {
  /// `marketplace.assignment_received` — buyurtma shu advokatga biriktirildi:
  /// javob oynasi (`seller_response_minutes`, standart 30 daqiqa) ichida
  /// qabul qilishi yoki rad etishi kerak; muddat — `acceptance_deadline_at`.
  assigned,

  /// `marketplace.assignment_deadline_soon` — javob muddati yaqin
  /// (`minutes_left`, eski `remaining_minutes` ham; backend oyna oxiriga
  /// yaqin yuboradi).
  reminder,

  /// `marketplace.reassignment_started` — operator buyurtmani qayta
  /// biriktirmoqda: kimga — ro'yxat qayta o'qilgach ma'lum bo'ladi (sizga
  /// bo'lsa — "Yangi"da paydo bo'ladi, sizdan bo'lsa — chiqib ketadi).
  reassigned,

  /// Buyurtma boshqa joyda hal bo'ldi (sababi — [NewOrderSignal.cause]):
  /// masalan, qabul qilindi (`order_accepted`, `service_chat_opened`) yoki
  /// call-markaz boshqa advokatga o'tkazdi (`assignment_revoked` —
  /// [NewOrderSignal.revoked]).
  settled,

  /// Boshqa marketplace hodisasi — faqat ro'yxatni yangilash uchun.
  refresh,

  /// Tezkor advokat so'rovi biriktirildi yoki o'tkazildi.
  urgent,

  /// Navbatga yangi hujjat so'rovi tushdi (`document_request.pool_created`).
  document,
}

/// Javob kutayotgan buyurtma boshqa joyda nima bilan hal bo'ldi.
enum NewOrderCause {
  /// `order_accepted` yoki `service_chat_opened` (2026-11-21: qabul
  /// qilinganda xizmat chati ochiladi) — qabul qilindi (masalan, veb-saytdan
  /// yoki boshqa telefondan).
  accepted,

  /// Buyurtma bekor qilindi yoki rad etildi (mijoz, operator).
  cancelled,

  /// Javob muddati o'tdi — buyurtma operatorga o'tdi (`assignment_expired`,
  /// `assignment_escalat*`).
  expired,

  /// Buyurtma boshqa mutaxassisga o'tdi (`reassignment_*`, `assignment_revoked`).
  reassigned,
}

/// `/ws/users/me` dagi hodisadan advokatning yangi ishiga oid ma'lumot (sof
/// funksiya, kontekstsiz). Hodisa to'g'ridan-to'g'ri (`marketplace.*`) yoki
/// bildirishnoma ichida (`notification.created` → `data.event`,
/// `marketplace_*` ko'rinishida) keladi — ikkalasi bir xil o'qiladi.
///
/// Web: `marketSignalOf` (`law/lib/services/marketplace.ts`), `MarketWatcher`.
/// Payload: `order_id`, `work_id`, `service_title`, `acceptance_deadline_at`,
/// `minutes_left` (eslatmada; eski `remaining_minutes`), ixtiyoriy
/// `seller_response_minutes`.
///
/// 2026-11-21 (MOBILE §3, §8; PART2 "Orders"): call-markaz buyurtmani boshqa
/// advokatga o'tkazsa, oldingi advokatga `marketplace.assignment_revoked`
/// `{order_id, reason: "reassigned", revoked_at}` (va shu nomli
/// bildirishnoma) keladi — [revoked]; qabul qilinganda
/// `marketplace.service_chat_opened` — javob muddati oroli yopiladi. Boshqa
/// hodisa nomlari o'ylab chiqarilmaydi.
@immutable
class NewOrderSignal {
  const NewOrderSignal({
    required this.event,
    required this.name,
    this.orderId = '',
    this.workId = '',
    this.serviceTitle = '',
    this.deadlineAt,
    this.minutesLeft,
    this.responseMinutes,
    this.recordId = '',
    this.cause,
    this.reason = '',
    this.revokedAt,
  });

  final NewOrderEvent event;

  /// Hodisa nomi, nuqtali ko'rinishda (`marketplace.assignment_received`).
  final String name;
  final String orderId;

  /// `MP-…` ish raqami ('' — yo'q).
  final String workId;

  /// Xizmat nomi — katalog matni (ekranda `serverText` bilan).
  final String serviceTitle;

  /// Javob muddati (`acceptance_deadline_at`).
  final DateTime? deadlineAt;

  /// Eslatmada: javob uchun qolgan daqiqalar.
  final int? minutesLeft;

  /// Javob oynasi, daqiqada (`seller_response_minutes`).
  final int? responseMinutes;

  /// Tezkor so'rov yoki hujjat so'rovi yozuvi id'si.
  final String recordId;

  /// [NewOrderEvent.settled] va [NewOrderEvent.reassigned] da — sababi.
  final NewOrderCause? cause;

  /// Backend aytgan sabab matni-kodi (`assignment_revoked` da `reason`,
  /// masalan `reassigned`; '' — yo'q).
  final String reason;

  /// Buyurtma advokatdan qaytarib olingan vaqt (`revoked_at`).
  final DateTime? revokedAt;

  /// Hodisa nomi (nuqtali): buyurtma qaytarib olindi.
  static const revokedEvent = 'marketplace.assignment_revoked';

  /// Buyurtma shu advokatdan qaytarib olindi (`assignment_revoked`):
  /// "Yangi" ro'yxatdan, nishondan, oroldan va oynadan darhol chiqadi.
  bool get revoked => name == revokedEvent;

  static final _settledCancel = RegExp(r'(order|purchase)_(cancelled|canceled|rejected)$');

  /// Hodisa advokatning yangi ishlariga tegishli bo'lmasa — null.
  static NewOrderSignal? of(Map<String, dynamic> ev) {
    final raw = str(ev['event']).trim();
    if (raw.isEmpty) return null;
    final wrapped = raw == 'notification.created';
    final notification = wrapped ? dict(ev['notification']) : const <String, dynamic>{};
    final note = wrapped ? dict(notification['data']) : const <String, dynamic>{};
    var name = wrapped ? _noteEvent(notification, note) : raw;
    if (name.startsWith('marketplace_')) name = 'marketplace.${name.substring('marketplace_'.length)}';
    final kind = _kindOf(name);
    if (kind == null) return null;
    final srcs = _sources(ev, note);
    String pickStr(List<String> keys, {List<String> objects = const []}) => _pick(srcs, keys, objects: objects);
    final minutes = intOrNull(pickStr(const ['minutes_left', 'remaining_minutes']));
    final response = intOrNull(pickStr(const ['seller_response_minutes']));
    final orderId = pickStr(const ['order_id', 'marketplace_order_id']);
    final recordId = pickStr(const ['record_id', 'urgent_request_id', 'request_id', 'document_request_id']);
    return NewOrderSignal(
      event: kind.$1,
      name: name,
      orderId: orderId.isNotEmpty ? orderId : _pick(srcs, const ['id'], objects: const ['order'], ownKeys: false),
      workId: pickStr(const ['work_id'], objects: const ['purchase_request', 'order']),
      serviceTitle: pickStr(const ['service_title'], objects: const ['order']),
      deadlineAt: dateOf(pickStr(const ['acceptance_deadline_at'], objects: const ['order'])),
      minutesLeft: minutes != null && minutes > 0 ? minutes : null,
      responseMinutes: response != null && response > 0 && response <= 1440 ? response : null,
      recordId: recordId.isNotEmpty
          ? recordId
          : _pick(srcs, const ['id'], objects: const ['urgent_request', 'document_request'], ownKeys: false),
      cause: kind.$2,
      reason: name == revokedEvent ? pickStr(const ['reason']) : '',
      revokedAt: name == revokedEvent ? dateOf(pickStr(const ['revoked_at'])) : null,
    );
  }

  /// Bildirishnomadagi hodisa nomi: `data.event`; u bo'lmasa — bildirishnoma
  /// qatorining o'z `event` / `event_type` / `type` maydoni, faqat
  /// `marketplace` hodisasi bo'lsa (masalan, inbox'dagi
  /// `marketplace.assignment_revoked`; bildirishnomalar modeli ham shu
  /// tartibda o'qiydi).
  static String _noteEvent(Map<String, dynamic> notification, Map<String, dynamic> data) {
    final own = str(data['event']).trim();
    if (own.isNotEmpty) return own;
    for (final k in const ['event', 'event_type', 'type']) {
      final v = str(notification[k]).trim();
      if (v.startsWith('marketplace')) return v;
    }
    return '';
  }

  static (NewOrderEvent, NewOrderCause?)? _kindOf(String name) {
    if (name == 'document_request.pool_created') return (NewOrderEvent.document, null);
    if (name.startsWith('urgent_advokat.')) {
      return name.contains('assigned') || name.endsWith('.transferred') ? (NewOrderEvent.urgent, null) : null;
    }
    if (!name.startsWith('marketplace.')) return null;
    if (name.endsWith('assignment_received')) return (NewOrderEvent.assigned, null);
    if (name.endsWith('assignment_deadline_soon')) return (NewOrderEvent.reminder, null);
    if (name == revokedEvent) return (NewOrderEvent.settled, NewOrderCause.reassigned);
    if (name == 'marketplace.service_chat_opened') return (NewOrderEvent.settled, NewOrderCause.accepted);
    if (name.endsWith('reassignment_started')) return (NewOrderEvent.reassigned, NewOrderCause.reassigned);
    if (RegExp(r'reassignment_(accepted|declined|expired)$').hasMatch(name)) {
      return (NewOrderEvent.settled, NewOrderCause.reassigned);
    }
    if (name.contains('assignment_escalat') || name.endsWith('assignment_expired')) {
      return (NewOrderEvent.settled, NewOrderCause.expired);
    }
    if (name.endsWith('order_accepted')) return (NewOrderEvent.settled, NewOrderCause.accepted);
    if (_settledCancel.hasMatch(name)) return (NewOrderEvent.settled, NewOrderCause.cancelled);
    return (NewOrderEvent.refresh, null);
  }

  /// Qiymat qidiriladigan joylar (web `signalSources`): hodisaning o'zi,
  /// `data`, `payload`, `data.payload`, `data.data`, bildirishnoma `data` si.
  static List<Map<String, dynamic>> _sources(Map<String, dynamic> ev, Map<String, dynamic> note) {
    final data = dict(ev['data']);
    final out = <Map<String, dynamic>>[ev];
    for (final s in [data, dict(ev['payload']), dict(data['payload']), dict(data['data']), note]) {
      if (s.isNotEmpty) out.add(s);
    }
    return out;
  }

  /// [keys] dan birinchi bo'sh bo'lmagan qiymat: avval manbalarning o'zida
  /// ([ownKeys] = false bo'lsa — o'tkazib yuboriladi), keyin ichki
  /// [objects] (masalan, `order`) da.
  static String _pick(
    List<Map<String, dynamic>> srcs,
    List<String> keys, {
    List<String> objects = const [],
    bool ownKeys = true,
  }) {
    String? read(Map<String, dynamic> s) {
      for (final k in keys) {
        final v = s[k];
        if ((v is String && v.trim().isNotEmpty) || (v is num && v.isFinite)) return '$v'.trim();
      }
      return null;
    }

    if (ownKeys) {
      for (final s in srcs) {
        final v = read(s);
        if (v != null) return v;
      }
    }
    for (final s in srcs) {
      for (final o in objects) {
        final v = read(dict(s[o]));
        if (v != null) return v;
      }
    }
    return '';
  }
}
