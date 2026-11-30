import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/router/routes.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_signal.dart';

/// Qaytarib olingan buyurtma oynasi sababi bilan shuncha turadi, keyin o'zi
/// yopiladi (oyna — `NewOrderSheet`, zaxira — `NewOrderAlertController`).
const newOrderRevokedFor = Duration(seconds: 3);

/// Oyna nega ochildi.
enum NewOrderReason {
  /// Yangi buyurtma keldi (socket yoki ro'yxatda yangi paydo bo'ldi).
  arrived,

  /// Javob muddati yaqin (`assignment_deadline_soon`).
  reminder,
}

/// Bitta yangi buyurtma ogohlantirishi: oyna (yoki qo'ng'iroq paytida
/// banner) shu ma'lumotdan chiziladi. [item] — eng so'nggi ma'lumot: avval
/// socket payload'idan (xizmat nomi, muddat), ro'yxat yangilangach —
/// navbatdagi to'liq yozuv (mijoz, savol).
@immutable
class NewOrderAlert {
  const NewOrderAlert({
    required this.item,
    required this.reason,
    required this.at,
    this.minutesLeft,
    this.confirmed = false,
  });

  final AnswerItem item;
  final NewOrderReason reason;

  /// Kelgan vaqti (UTC).
  final DateTime at;

  /// Eslatmada: server aytgan qolgan daqiqalar.
  final int? minutesLeft;

  /// Buyurtma navbatda ko'rindi (faqat payload emas): keyin navbatdan
  /// chiqib ketsa — boshqa joyda hal bo'lgan.
  final bool confirmed;

  String get id => item.id;

  NewOrderAlert copyWith({AnswerItem? item, NewOrderReason? reason, int? minutesLeft, bool? confirmed}) =>
      NewOrderAlert(
        item: item ?? this.item,
        reason: reason ?? this.reason,
        at: at,
        minutesLeft: minutesLeft ?? this.minutesLeft,
        confirmed: confirmed ?? this.confirmed,
      );

  @override
  bool operator ==(Object other) =>
      other is NewOrderAlert &&
      identical(other.item, item) &&
      other.reason == reason &&
      other.at == at &&
      other.minutesLeft == minutesLeft &&
      other.confirmed == confirmed;

  @override
  int get hashCode => Object.hash(identityHashCode(item), reason, at, minutesLeft, confirmed);
}

/// Engil xabar turi (javob — oyna emas, sahifada).
enum NewWorkKind {
  /// Tezkor advokat so'rovi biriktirildi.
  urgent,

  /// Navbatga yangi hujjat so'rovi tushdi.
  document,
}

/// Yuqorida qisqa turadigan engil xabar: Tezkor so'rov yoki hujjat so'rovi.
@immutable
class NewWorkNotice {
  const NewWorkNotice({required this.kind, required this.at, this.recordId = ''});

  final NewWorkKind kind;

  /// Kelgan vaqti (UTC) — bir xil xabarlar ajralsin.
  final DateTime at;

  /// So'rov id'si ('' — noma'lum: ro'yxat ochiladi).
  final String recordId;

  /// Bosilganda ochiladigan sahifa.
  String get route => switch (kind) {
    NewWorkKind.urgent => recordId.isEmpty ? Routes.sellerUrgentList : Routes.sellerUrgent(recordId),
    NewWorkKind.document => Routes.sellerDocumentsList,
  };

  @override
  bool operator ==(Object other) =>
      other is NewWorkNotice && other.kind == kind && other.at == at && other.recordId == recordId;

  @override
  int get hashCode => Object.hash(kind, at, recordId);
}

/// Ogohlantirish qanday ko'rinadi.
enum NewOrderView {
  /// Pastki oyna: [Rad etish] [Qabul qilish].
  sheet,

  /// Faol qo'ng'iroq paytida — tepada ovozsiz kichik banner.
  banner,
}

/// Ekranga nima chiqishi kerak (`NewOrderAlertHost` shuni chizadi).
@immutable
class NewOrderAlertState {
  const NewOrderAlertState({
    this.current,
    this.view = NewOrderView.sheet,
    this.others = 0,
    this.gone = false,
    this.notice,
    this.goneCause,
  });

  static const idle = NewOrderAlertState();

  /// Hozir ko'rsatiladigan (yoki ko'rsatilayotgan) buyurtma; null — yo'q
  /// (yoki ilova qulfi, kirish animatsiyasi kutilmoqda).
  final NewOrderAlert? current;
  final NewOrderView view;

  /// Yana nechta buyurtma javob kutmoqda ([current] dan tashqari).
  final int others;

  /// [current] boshqa joyda hal bo'ldi (navbatdan chiqdi, shu ilovada javob
  /// berilmagan) — oyna "Endi javob kerak emas" ko'rsatadi.
  final bool gone;

  /// [gone] sababi (ma'lum bo'lsa): [NewOrderCause.reassigned] — call-markaz
  /// buyurtmani boshqa advokatga o'tkazdi (`assignment_revoked`, [revoked]).
  final NewOrderCause? goneCause;

  /// [current] shu advokatdan qaytarib olindi (2026-11-21): oyna "Buyurtma
  /// boshqa mutaxassisga o'tdi" ko'rsatadi, javob tugmalari yo'q va ~3 s dan
  /// keyin o'zi yopiladi.
  bool get revoked => gone && goneCause == NewOrderCause.reassigned;

  /// Engil xabar (Tezkor, hujjat so'rovi).
  final NewWorkNotice? notice;

  @override
  bool operator ==(Object other) =>
      other is NewOrderAlertState &&
      other.current == current &&
      other.view == view &&
      other.others == others &&
      other.gone == gone &&
      other.goneCause == goneCause &&
      other.notice == notice;

  @override
  int get hashCode => Object.hash(current, view, others, gone, notice, goneCause);
}
