import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/router/routes.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_signal.dart';

/// Javob muddati Live Activity'si (Dynamic Island, ekran qulfi) qaysi ish
/// uchun: javob kutayotgan bitta buyurtma — navbatdagi yozuv
/// ([fromItem]), kabinet qatori ([fromCabinet]) yoki socket payload'i
/// ([fromSignal], ro'yxat hali yangilanmagan bo'lsa).
///
/// Ekran qulfini har kim ko'radi: bu yerda faqat xizmat nomi bor — mijoz
/// savoli, ismi va telefoni yo'q.
@immutable
class DeadlineTarget {
  const DeadlineTarget({
    required this.id,
    required this.route,
    this.serviceName = '',
    this.createdAt,
    this.deadlineAt,
    this.responseMinutes,
  });

  /// Buyurtma id'si.
  final String id;

  /// Bosilganda ochiladigan sahifa (buyurtma yoki taklif).
  final String route;

  /// Xizmat nomi — katalog matni (o'girilmagan; ko'rsatishda `serverTextIn`).
  final String serviceName;
  final DateTime? createdAt;

  /// Javob muddati — faqat backenddan; null — muddatsiz (orol ochilmaydi).
  final DateTime? deadlineAt;

  /// Javob oynasi, daqiqada (`seller_response_minutes`); null — noma'lum.
  final int? responseMinutes;

  /// Kabinetdagi `new_orders[]` qatori: marketplace — buyurtma sahifasi,
  /// boshqasi (`GET /orders` taklifi) — taklif sahifasi.
  factory DeadlineTarget.fromCabinet(CabinetOrder o) => DeadlineTarget(
    id: o.id,
    route: o.source.toLowerCase() == 'marketplace' ? Routes.sellerOrder(o.id) : Routes.sellerOffer(o.id),
    serviceName: o.serviceName,
    createdAt: o.createdAt,
    deadlineAt: o.deadlineAt,
    responseMinutes: o.responseMinutes,
  );

  /// "Javob kutilmoqda" navbatidagi yozuv (marketplace buyurtmasi, taklif va
  /// kabinet birlashtirilgan). Nomi — faqat xizmat nomi maydonlaridan
  /// (`AnswerItem.title` taklif/kabinetda mijoz savoli bo'lishi mumkin).
  factory DeadlineTarget.fromItem(AnswerItem i) {
    String first(Iterable<String?> values) =>
        values.firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => '') ?? '';
    return DeadlineTarget(
      id: i.id,
      route: i.route,
      serviceName: first([i.order?.title, i.offer?.serviceName, i.cabinet?.serviceName]),
      createdAt: i.createdAt,
      deadlineAt: i.deadlineAt,
      // Kabinet qatori (2026-11-21: har yangi buyurtmada), bo'lmasa buyurtmaning o'zi.
      responseMinutes: i.cabinet?.responseMinutes ?? i.order?.responseMinutes,
    );
  }

  /// `marketplace.assignment_received` payload'i — ro'yxat qayta o'qilguncha.
  factory DeadlineTarget.fromSignal(NewOrderSignal s) => DeadlineTarget(
    id: s.orderId,
    route: Routes.sellerOrder(s.orderId),
    serviceName: s.serviceTitle,
    deadlineAt: s.deadlineAt,
    responseMinutes: s.responseMinutes,
  );

  /// Muddati [now] dan keyin (javob berish mumkin).
  bool openAt(DateTime now) => deadlineAt?.isAfter(now) ?? false;

  /// Yangi ma'lumot bilan to'ldirish: bo'sh maydonlar eskisidan olinadi
  /// (payload'dagi oyna yoki nom ro'yxatda bo'lmasa yo'qolmasin).
  DeadlineTarget mergedWith(DeadlineTarget? old) {
    if (old == null || old.id != id) return this;
    return DeadlineTarget(
      id: id,
      route: route,
      serviceName: serviceName.trim().isNotEmpty ? serviceName : old.serviceName,
      createdAt: createdAt ?? old.createdAt,
      deadlineAt: deadlineAt ?? old.deadlineAt,
      responseMinutes: responseMinutes ?? old.responseMinutes,
    );
  }
}
