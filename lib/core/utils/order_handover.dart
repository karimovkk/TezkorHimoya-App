import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Mijoz buyurtmasida mutaxassis haqiqatan almashtirilganmi — Buyurtmalar va
/// bosh sahifa kartasi uchun BITTA qoida (2026-11-23, GM A1: mutaxassisni o'zi
/// tanlagan mijozga "Buyurtmangiz boshqa mutaxassisga topshirildi" chiqardi,
/// ismi o'rnida "Tayinlanmoqda" turardi).
///
/// Backend maydonlari:
/// - `waiting_replacement_acceptance` — shartnoma (2026-10-26 §9): yangi
///   mutaxassis qabul qilmaguncha mijozga hech qanday mutaxassis ko'rsatilmaydi.
///   2026-10-27 dan har buyurtma avval to'lanadi, so'ng mutaxassisga boradi —
///   ya'ni har biriktirish "to'langan, qabul kutilmoqda" ko'rinishida. Bayroq
///   birinchi biriktirishda ham kelishi mumkin (backend savoli), shuning uchun
///   uning o'zi almashtirishni isbotlamaydi;
/// - `reassignment_history[]` (backend javobi 2026-10-28 §2.2; web
///   `reassignmentOf`) — almashtirish yozuvlari ([OrderHandoverRow]).
///
/// Qoida:
/// - [happened] — tarixda kamida bitta haqiqiy almashtirish yozuvi bor
///   ([OrderHandoverRow.handover]); faqat shunda "boshqa mutaxassisga
///   topshirildi" matnlari;
/// - [hideSeller] — bayroq bor va almashtirish bo'lgan, yoki tarix javobda
///   umuman yo'q (ro'yxat qatorida bo'lmasligi mumkin — ehtiyot uchun nomzod
///   yashiriladi). Tarix kelgan, lekin almashtirish yo'q — buyurtmadagi
///   mutaxassis mijozning o'zi tanlagani (yoki birinchi biriktirilgan):
///   ismi ko'rsatiladi.
class OrderHandover {
  const OrderHandover({required this.flag, required this.rows, required this.historyKnown});

  /// `waiting_replacement_acceptance == true` (yuqori darajada yoki `details` ichida).
  final bool flag;

  /// Almashtirish tarixi (javob tartibida).
  final List<OrderHandoverRow> rows;

  /// `reassignment_history` javobda ro'yxat sifatida bor (bo'sh bo'lsa ham).
  final bool historyKnown;

  /// Haqiqiy almashtirish bo'lgan.
  bool get happened => rows.any((r) => r.handover);

  /// Mutaxassis (ism, telefon, id) mijozga ko'rsatilmaydi.
  bool get hideSeller => flag && (happened || !historyKnown);

  /// Buyurtma qatoridan (web kabi: yuqori daraja, bo'lmasa `details`).
  factory OrderHandover.of(Map<String, dynamic> d, [Map<String, dynamic> details = const {}]) {
    final raw = d['reassignment_history'] ?? details['reassignment_history'];
    return OrderHandover(
      flag: (d['waiting_replacement_acceptance'] ?? details['waiting_replacement_acceptance']) == true,
      rows: mapList(raw, OrderHandoverRow.fromJson),
      historyKnown: raw is List,
    );
  }
}

/// Bitta almashtirish yozuvi (`reassignment_history[]`): avvalgi va yangi
/// mutaxassis, holat, mijoz ko'radigan sabab va vaqt. Operatorning ichki
/// izohlari bu javobga kelmaydi.
class OrderHandoverRow {
  const OrderHandoverRow({
    required this.previousId,
    required this.previousName,
    required this.newId,
    required this.newName,
    this.status = '',
    this.reason = '',
    this.reassignedAt,
  });

  /// Avvalgi mutaxassis: `previous_seller{id|user_id, name|full_name}` yoki
  /// `previous_seller_user_id` ('' — backend bermagan).
  final String previousId;
  final String previousName;

  /// Yangi mutaxassis: `new_seller{…}` yoki `new_seller_user_id`. U qabul
  /// qilmaguncha mijozga berilmasligi mumkin ('').
  final String newId;
  final String newName;

  /// Kichik harflarda (`waiting_seller_response`, `accepted`, ...).
  final String status;

  /// Mijoz ko'radigan sabab (`client_visible_reason`).
  final String reason;
  final DateTime? reassignedAt;

  /// Haqiqiy almashtirish: avvalgi mutaxassis ma'lum va yangisi boshqa odam
  /// (yoki hali yashirin). Almashtirish emas: avvalgisi yo'q, yangisi ma'lum
  /// yozuv (birinchi biriktirish) va o'sha mutaxassisga qayta yuborish. Hech
  /// kim ko'rsatilmagan yozuv — almashtirish deb olinadi (tarix shu uchun bor).
  bool get handover {
    final hasPrevious = previousId.isNotEmpty || previousName.isNotEmpty;
    if (!hasPrevious) return newId.isEmpty && newName.isEmpty;
    return newId.isEmpty || newId != previousId;
  }

  static ({String id, String name}) _person(Object? v, Object? idKey) {
    final d = dict(v);
    return (id: str(d['id'] ?? d['user_id'] ?? idKey).trim(), name: str(d['name'] ?? d['full_name']).trim());
  }

  factory OrderHandoverRow.fromJson(Map<String, dynamic> d) {
    final previous = _person(d['previous_seller'], d['previous_seller_user_id']);
    final next = _person(d['new_seller'], d['new_seller_user_id']);
    return OrderHandoverRow(
      previousId: previous.id,
      previousName: previous.name,
      newId: next.id,
      newName: next.name,
      status: str(d['status']).trim().toLowerCase(),
      reason: str(d['client_visible_reason']).trim(),
      reassignedAt: dateOf(d['reassigned_at']),
    );
  }
}
