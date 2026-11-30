import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';

/// Advokat buyurtmasining holati — ish kartasining pastki joyi va buyurtma
/// sahifasidagi asosiy amal shundan tanlanadi.
enum SellerOrderKind {
  /// Biriktirish javob kutyapti (qabul / rad etish).
  awaiting,

  /// Buyurtma hali rasmiylashtirilmoqda (platforma tasdig'i kutilmoqda) —
  /// ro'yxatlarda ko'rsatilmaydi, sahifada faqat holat.
  preparing,

  /// Ishga tayyor, ish hali boshlanmagan.
  start,

  /// Ish jarayonida — topshirish muddati sanaladi.
  working,

  /// Ish vaqtincha to'xtatilgan (backend holati).
  paused,

  /// Bekor qilish so'rovi ko'rib chiqilmoqda.
  review,

  /// Operator qarori kutilmoqda (`resolution_required`).
  resolving,

  /// Natija topshirilgan, mijoz hali baholamagan.
  delivered,

  /// Mijoz baholagan.
  rated,

  /// Bekor qilingan.
  cancelled,
}

/// Advokat yo'li (2026-11-21, v3 "A"): Qabul → Boshlash → Bajarish →
/// Topshirish — mijozning ish kartasi tilida, lekin advokat ishining
/// bosqichlari bilan. Ro'yxat kartasi, buyurtma sahifasi va "Jarayon
/// tarixi" bitta qoidani o'qiydi.
///
/// Qadamlar ([step]): 1 — qabul (javob, rasmiylashtirish),
/// 2 — boshlash (ishga tayyor), 3 — bajarish (ish, to'xtatilgan ish, bekor
/// qilish so'rovi), 4 — topshirish (natija topshirilgan); 0 — bekor
/// qilingan (yo'l chizilmaydi). Bosqich — mavjud qoida ([marketPhaseOf]).
///
/// Sanoq ([deadline]) faqat backenddan: javob muddati
/// (`acceptance_deadline_at`) yoki topshirish muddati
/// (`expected_completed_at`, muddat to'xtatilmagan bo'lsa). O'zimiz muddat
/// qo'ymaymiz.
class SellerOrderCase {
  SellerOrderCase._(this.order, this.view, this.kind, this.step);

  factory SellerOrderCase.of(SellerOrder o) {
    final v = SellerOrderView(o);
    return SellerOrderCase._(o, v, _kindOf(v), _stepOf(v.phase));
  }

  final SellerOrder order;
  final SellerOrderView view;
  final SellerOrderKind kind;

  /// 1..4; 0 — bekor qilingan.
  final int step;

  /// Advokat yo'li belgilari: qabul (qo'l berish) → boshlash (raketa) →
  /// bajarish va topshirish (mijozdagi "Jarayonda" va "Natija" belgilari).
  static const trackImages = <String>[
    'assets/images/glyphs/handshake.png',
    'assets/images/glyphs/rocket.png',
    'assets/images/statuses/work.png',
    'assets/images/statuses/done.png',
  ];

  /// Qadam nomlari: Qabul, Boshlash, Bajarish, Topshirish.
  static List<String> trackLabels(AppLocalizations l) => [
    l.sellerOrdersStepAccept,
    l.sellerOrdersStepStart,
    l.sellerOrdersStepWork,
    l.sellerOrdersStepDeliver,
  ];

  /// Muddat oynasi taxmini shundan uzun bo'lsa — ishonchsiz (halqa yo'q, sanoq yuradi).
  static const _maxAnswerWindow = Duration(hours: 3);

  static SellerOrderKind _kindOf(SellerOrderView v) {
    final o = v.order;
    switch (v.phase) {
      case MarketPhase.cancelled:
        return SellerOrderKind.cancelled;
      case MarketPhase.rated:
        return SellerOrderKind.rated;
      case MarketPhase.completed:
        return SellerOrderKind.delivered;
      case MarketPhase.pending || MarketPhase.ready || MarketPhase.inProgress || MarketPhase.review:
        break;
    }
    if (v.resolutionRequired) return SellerOrderKind.resolving;
    switch (v.phase) {
      case MarketPhase.review:
        return SellerOrderKind.review;
      case MarketPhase.inProgress:
        return o.workPaused ? SellerOrderKind.paused : SellerOrderKind.working;
      case MarketPhase.pending:
        if (v.showAssignment) return SellerOrderKind.awaiting;
        if (o.workPaused) return SellerOrderKind.paused;
        return SellerOrderKind.preparing;
      case MarketPhase.ready:
        // Server boshlashga ruxsat bergan bo'lsa — ish to'xtatilgan bo'lsa ham
        // boshlash mumkin (web `StartWork`; pauza boshlashni to'smaydi).
        if (v.showStart) return SellerOrderKind.start;
        if (o.workPaused) return SellerOrderKind.paused;
        // Server boshlash qadamisiz yakunlashga ruxsat bergan (web `canComplete`).
        return v.canComplete ? SellerOrderKind.working : SellerOrderKind.start;
      case MarketPhase.completed || MarketPhase.rated || MarketPhase.cancelled:
        return SellerOrderKind.delivered;
    }
  }

  static int _stepOf(MarketPhase p) => switch (p) {
    MarketPhase.cancelled => 0,
    MarketPhase.pending => 1,
    MarketPhase.ready => 2,
    MarketPhase.inProgress || MarketPhase.review => 3,
    MarketPhase.completed || MarketPhase.rated => 4,
  };

  /// "Faol" ro'yxatidagi ish: ochiq, javob kutmayotgan (javob kutayotgani —
  /// "Yangi" da) va rasmiylashtirilayotgan emas. Buyurtmalar tabi va bosh
  /// sahifadagi "Jarayondagi ishlar" — bitta qoida ([activeOrderCases]).
  bool get active => !finished && kind != SellerOrderKind.awaiting && kind != SellerOrderKind.preparing;

  /// Yakunlangan filtrida (natija topshirilgan, baholangan, bekor qilingan).
  bool get finished =>
      kind == SellerOrderKind.delivered || kind == SellerOrderKind.rated || kind == SellerOrderKind.cancelled;

  /// Sanoq muddati: javob (biriktirish) yoki topshirish (ish jarayonida,
  /// muddat to'xtatilmagan). null — sanoq yo'q.
  DateTime? get deadline => switch (kind) {
    SellerOrderKind.awaiting => order.assignmentDeadlineAt,
    SellerOrderKind.working => order.deadlinePaused ? null : order.expectedCompletedAt,
    _ => null,
  };

  /// Hozirgi doira atrofidagi halqa: muddatdan qolgan ulush (1 — to'liq, 0 —
  /// tugadi). Javobda oyna — backend aytgan javob oynasi
  /// (`seller_response_minutes`, 2026-11-21: boshlanishi = muddat − oyna),
  /// u bo'lmasa yaratilgandan muddatgacha (3 soatdan uzun bo'lsa —
  /// ishonchsiz); ishda — boshlangandan topshirishgacha; noma'lum bo'lsa —
  /// null (halqa yo'q, o'zimiz oyna qo'ymaymiz).
  double? ringAt(DateTime now) {
    final d = deadline;
    if (d == null) return null;
    final left = d.difference(now);
    if (left <= Duration.zero) return 0;
    final minutes = order.responseMinutes;
    if (kind == SellerOrderKind.awaiting && minutes != null && minutes > 0) {
      final window = Duration(minutes: minutes);
      return (left.inMilliseconds / window.inMilliseconds).clamp(0.0, 1.0).toDouble();
    }
    final from = kind == SellerOrderKind.awaiting ? order.createdAt : order.startedAt;
    if (from == null) return null;
    final window = d.difference(from);
    if (window <= Duration.zero) return null;
    if (kind == SellerOrderKind.awaiting && window > _maxAnswerWindow) return null;
    return (left.inMilliseconds / window.inMilliseconds).clamp(0.0, 1.0).toDouble();
  }

  /// Faol ro'yxatdagi navbat: advokatdan amal kutilayotganlar birinchi —
  /// ishni boshlash (1), muddatli ish (2, muddat bo'yicha), muddatsiz ish (3),
  /// qolgani — mijoz yoki operatorni kutish (4).
  int priority(String viewerId, {DateTime? now}) => switch (kind) {
    SellerOrderKind.start when view.showStart => 1,
    SellerOrderKind.working => deadline != null ? 2 : 3,
    _ => 4,
  };
}

/// Faol buyurtmalar navbati: [SellerOrderCase.priority] bo'yicha, bir xil
/// navbatda — muddati yaqini birinchi (muddatsizlari keyin), teng bo'lsa —
/// server tartibi saqlanadi.
List<SellerOrderCase> sortActiveCases(Iterable<SellerOrderCase> cases, String viewerId, {DateTime? now}) {
  final at = now ?? DateTime.now().toUtc();
  final rows = cases.indexed.toList()
    ..sort((a, b) {
      final p = a.$2.priority(viewerId, now: at).compareTo(b.$2.priority(viewerId, now: at));
      if (p != 0) return p;
      final x = a.$2.deadline;
      final y = b.$2.deadline;
      final d = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : x.compareTo(y));
      return d != 0 ? d : a.$1.compareTo(b.$1);
    });
  return [for (final (_, c) in rows) c];
}

/// Faol buyurtmalar ([SellerOrderCase.active]) navbat tartibida
/// ([sortActiveCases]) — Buyurtmalar tabining "Faol" filtri va bosh sahifadagi
/// "Jarayondagi ishlar" shu ro'yxatni o'qiydi (son ham, tartib ham, qadam ham
/// bir xil).
List<SellerOrderCase> activeOrderCases(Iterable<SellerOrder> orders, String viewerId, {DateTime? now}) =>
    sortActiveCases([for (final o in orders) SellerOrderCase.of(o)].where((c) => c.active), viewerId, now: now);
