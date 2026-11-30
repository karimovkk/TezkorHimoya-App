import 'package:tezkor_himoya_app/features/seller/data/work/models/contact_sla.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_duration.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';

/// Advokat buyurtmasining vaqt qoidalari: ish kartasidagi sanoq qaysi
/// muddatga, ish kunlari, kechikish, "hozir boshlasangiz" taxmini va
/// mijoz bilan bog'lanish holati. Hamma muddat — backenddan; ilova o'zi
/// muddat qo'ymaydi.
///
/// Web: `components/marketplace/order/deadline.ts`, `contactSlaTime.ts`,
/// `StartWork.tsx` (`dueIfStartedNow`), `useOrderDetail.ts` (`placementOf`).
abstract final class OrderTiming {
  /// `runtime-configuration` joyi (backend kalitlari): kutish, ish jarayoni
  /// va ko'rib chiqish — `in_progress`, qolgani — ishga tayyor buyurtma.
  static String placementOf(MarketPhase p) => switch (p) {
    MarketPhase.pending => ServiceRuntime.waitingPlacement,
    MarketPhase.inProgress || MarketPhase.review => 'in_progress',
    _ => ServiceRuntime.readyPlacement,
  };

  /// Qayta bajarish (shikoyatdan keyin) ish jarayonida.
  static bool reworking(SellerOrderCase c) =>
      c.order.rework.required && (c.kind == SellerOrderKind.working || c.kind == SellerOrderKind.paused);

  /// Mijozning baholash oynasi ochiq va hali baholanmagan (natija topshirilgan).
  static bool ratingOpen(SellerOrderCase c) =>
      c.kind == SellerOrderKind.delivered && c.order.ratingWindow.open && c.order.ratingValue <= 0;

  /// Ish kartasidagi sanoq: javob muddati (biriktirish), qayta bajarish yoki
  /// topshirish muddati (ish jarayonida, to'xtatilmagan) yoki mijozning
  /// baholash oynasi (natija topshirilgach). null — sanoq yo'q.
  static DateTime? caseDeadline(SellerOrderCase c) {
    final o = c.order;
    if (reworking(c) && c.kind == SellerOrderKind.working && !o.deadlinePaused) {
      return o.rework.deadlineAt ?? o.expectedCompletedAt;
    }
    if (ratingOpen(c)) return o.ratingWindow.expiresAt;
    return c.deadline;
  }

  static DateTime _day(DateTime d) {
    final l = d.toLocal();
    return DateTime(l.year, l.month, l.day);
  }

  /// Dushanba–juma.
  static bool isBusinessDay(DateTime d) => d.weekday != DateTime.saturday && d.weekday != DateTime.sunday;

  /// Bugundan keyingi kundan [due] kunigacha (shu kun ham) ish kunlari soni
  /// (shanba va yakshanba hisoblanmaydi). Muddat o'tgan — 0.
  static int businessDaysLeft(DateTime now, DateTime due) {
    if (!due.isAfter(now)) return 0;
    var cur = _day(now);
    final end = _day(due);
    var n = 0;
    for (var guard = 0; guard < 3700; guard++) {
      cur = DateTime(cur.year, cur.month, cur.day + 1);
      if (cur.isAfter(end)) break;
      if (isBusinessDay(cur)) n++;
    }
    return n;
  }

  /// Kalendar kunlari (yuqoriga yaxlitlab).
  static int calendarDaysLeft(DateTime now, DateTime due) {
    final ms = due.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / Duration.millisecondsPerDay).ceil();
  }

  /// Hozir boshlansa, topshirish muddati qachon bo'lardi — faqat kalendar
  /// vaqti (ish kunlari backend qoidasiga bog'liq — null). Haqiqiy sanani
  /// boshlaganda backend belgilaydi.
  static DateTime? dueIfStartedNow(DateTime now, WorkDuration? d) {
    if (d == null || !d.known || d.business) return null;
    final n = d.value.round();
    return switch (d.unit) {
      'minute' => now.add(Duration(minutes: n)),
      'hour' => now.add(Duration(hours: n)),
      'day' => now.add(Duration(days: n)),
      'week' => now.add(Duration(days: 7 * n)),
      'month' => DateTime.utc(now.year, now.month + n, now.day, now.hour, now.minute, now.second),
      _ => null,
    };
  }

  /// Mijoz bilan bog'lanish muddati ko'rinadimi: ishga tayyor, ish va ko'rib
  /// chiqish bosqichlarida (javob kutilayotganda — javob sanog'i yetarli;
  /// yopilganda — yo'q).
  static bool contactShows(SellerOrderCase c) {
    final sla = c.order.contactSla;
    if (sla.deadlineAt == null && sla.startedAt == null) return false;
    if (c.kind == SellerOrderKind.awaiting) return false;
    return const {MarketPhase.ready, MarketPhase.inProgress, MarketPhase.review}.contains(c.view.phase);
  }
}

/// Mijoz bilan bog'lanish holati: bog'lanilgan, sanoq ketmoqda, muddat
/// o'tdi yoki muddat yo'q. "O'tdi" faqat soatni qayta chizadi — buzilishni
/// backend hal qiladi (sanoq tugaganda buyurtma qayta o'qiladi).
enum ContactSlaState { started, running, late, none }

ContactSlaState contactSlaStateOf(ContactSla sla, Duration? left) {
  if (sla.started) return ContactSlaState.started;
  if (left == null) return ContactSlaState.none;
  return left > Duration.zero ? ContactSlaState.running : ContactSlaState.late;
}

/// Topshirish muddati qatori uchun: kechikish (kun yoki soatda).
typedef OverdueParts = ({int days, int hours});

/// [due] dan beri qancha kechikdi: bir kundan ko'p — kunlar, aks holda
/// soatlar (kamida 1).
OverdueParts overdueOf(DateTime now, DateTime due) {
  final late = now.difference(due);
  if (late.inDays >= 1) return (days: late.inDays, hours: 0);
  return (days: 0, hours: late.inHours < 1 ? 1 : late.inHours);
}

/// Buyurtmaning to'xtatilgan muddatidan qolgan vaqt (null — aytilmagan).
Duration? pausedLeftOf(SellerOrder o) {
  final s = o.deadlineRemainingSeconds;
  if (s == null || s <= 0) return null;
  return Duration(seconds: s.round());
}
