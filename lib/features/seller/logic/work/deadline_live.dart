import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_target.dart';

/// Javob muddati Live Activity'si qanday yakunlandi — ekran qulfidagi
/// yakuniy matn shundan (2026-11-21: doim "Javob berildi" emas).
enum DeadlineEnd {
  /// Shu ilovada yoki boshqa joyda qabul qilindi.
  accepted,

  /// Rad etildi.
  declined,

  /// Boshqa mutaxassis oldi (javobga 409).
  taken,

  /// Javob muddati o'tdi.
  expired,

  /// Buyurtma boshqa mutaxassisga o'tdi (qayta biriktirildi).
  reassigned,

  /// Buyurtma bekor qilindi.
  cancelled,

  /// Javob endi kerak emas — sababi noma'lum (ro'yxatdan chiqdi).
  closed,
}

/// Buyurtmaga javob berish muddati — Live Activity (Dynamic Island va ekran
/// qulfi) matnlari va vaqtlari. Sof funksiyalar: kontekst kerak emas
/// (`lookupAppLocalizations` bilan ham ishlaydi).
///
/// Native ko'rinish (`ios/TezkorLiveActivity/`) halqani
/// [LiveContent.startedAt] dan [LiveContent.endsAt] gacha kamaytiradi;
/// muddat (`staleAt`) o'tganda ilova yangilamasa ham o'zi qizil "muddati
/// tugadi" ko'rinishiga o'tadi va sarlavha o'rnida [LiveHeader.staleText]
/// chiqadi. Holatlar (native `phase`, [DeadlineLivePhase]): `waiting` va
/// yakunlar — sababi sarlavhada ([DeadlineEnd], [phaseOf]).
abstract final class DeadlineLive {
  /// Javob oynasi zaxirasi — server oynani (`seller_response_minutes`)
  /// bermaganda (ilovadagi halqa va web ham 30 daqiqa).
  static const window = Duration(minutes: 30);

  /// Bir vaqtda bir nechta Live Activity bo'lsa, ustunligi (0–100).
  static const relevance = 70.0;

  /// Yakuniy holat (javob berildi, rad etildi, boshqasi oldi…) ekran qulfida
  /// shuncha turadi.
  static const answeredFor = Duration(seconds: 30);

  /// "Javob muddati tugadi" ekran qulfida shuncha turadi.
  static const expiredFor = Duration(minutes: 5);

  /// Ikkinchi qator uzunligi (belgilarda): bitta qator va ActivityKit
  /// holati 4 KB dan oshmasin.
  static const subtitleMax = 80;

  static final _spaces = RegExp(r'\s+');

  /// Kabinet qatori uchun sarlavha (eski chaqiruvlar; [headerOf] ning o'zi).
  static LiveHeader header(AppLocalizations l, CabinetOrder o) => headerOf(l, DeadlineTarget.fromCabinet(o));

  /// Kabinet qatori bosilganda ochiladigan sahifa: marketplace buyurtmasi —
  /// buyurtma sahifasi (qabul/rad kartasi), `GET /orders` taklifi — taklif sahifasi.
  static String route(CabinetOrder o) => DeadlineTarget.fromCabinet(o).route;

  /// O'zgarmas qism: tur, buyurtma, nomlar va bosilganda ochiladigan sahifa.
  /// Til almashsa Live Activity qayta yaratiladi (bu qism yangilanmaydi).
  /// Kengaygan orol va ekran qulfida bitta tugma — "Javob berish" (buyurtma
  /// sahifasi: [Rad etish] [Qabul qilish]); muddat o'tganda native chizmaydi.
  static LiveHeader headerOf(AppLocalizations l, DeadlineTarget t) => LiveHeader(
    kind: LiveKind.deadline,
    refId: t.id,
    appName: l.commonAppName,
    headline: l.sellerWorkLiveHeadline,
    route: t.route,
    staleText: l.sellerWorkLiveExpired,
    actions: [LiveAction(label: l.newOrderLiveAnswer, route: t.route)],
  );

  /// Javob kutilmoqda: halqa oyna boshidan muddatgacha kamayadi. [count] —
  /// yana nechta buyurtma javob kutmoqda (orolda "+N").
  static LiveContent waiting(AppLocalizations l, DeadlineTarget t, {int count = 0}) {
    final deadline = t.deadlineAt;
    final more = count < 0 ? 0 : count;
    return LiveContent(
      phase: DeadlineLivePhase.waiting,
      title: l.sellerWorkLiveTitle,
      subtitle: subtitle(l, t.serviceName),
      startedAt: deadline == null ? null : windowStart(deadline, t.createdAt, minutes: t.responseMinutes),
      endsAt: deadline,
      timerLabel: l.sellerWorkLiveLeft,
      count: more,
      countLabel: more > 0 ? l.newOrderLiveMore(more) : '',
    );
  }

  /// Yakuniy holat ([end] — sababi): taymersiz, faqat sarlavha va xizmat nomi.
  static LiveContent ended(AppLocalizations l, DeadlineTarget t, DeadlineEnd end) =>
      LiveContent(phase: phaseOf(end), title: endTitle(l, end), subtitle: subtitle(l, t.serviceName));

  /// Native bosqich (belgi va rang shundan): qabul — ko'k ✓, rad / boshqasi
  /// oldi / boshqasiga o'tdi — kulrang, muddat o'tdi — qizil; bekor qilingan
  /// va sababi noma'lumi — umumiy "javob berildi" ko'rinishi.
  static String phaseOf(DeadlineEnd end) => switch (end) {
    DeadlineEnd.accepted => DeadlineLivePhase.accepted,
    DeadlineEnd.declined => DeadlineLivePhase.declined,
    DeadlineEnd.taken => DeadlineLivePhase.taken,
    DeadlineEnd.expired => DeadlineLivePhase.expired,
    DeadlineEnd.reassigned => DeadlineLivePhase.reassigned,
    DeadlineEnd.cancelled || DeadlineEnd.closed => DeadlineLivePhase.answered,
  };

  /// Yakuniy holat ekran qulfida qancha turadi.
  static Duration endsFor(DeadlineEnd end) => end == DeadlineEnd.expired ? expiredFor : answeredFor;

  static String endTitle(AppLocalizations l, DeadlineEnd end) => switch (end) {
    DeadlineEnd.accepted => l.newOrderLiveAccepted,
    DeadlineEnd.declined => l.newOrderLiveDeclined,
    DeadlineEnd.taken => l.newOrderLiveTaken,
    DeadlineEnd.expired => l.sellerWorkLiveExpired,
    DeadlineEnd.reassigned => l.newOrderLiveReassigned,
    DeadlineEnd.cancelled => l.newOrderLiveCancelled,
    DeadlineEnd.closed => l.newOrderLiveClosed,
  };

  /// Yangi buyurtma kelganda orol bir lahza kattalashadi.
  static LiveAlert arrived(AppLocalizations l, DeadlineTarget t) =>
      LiveAlert(title: l.newOrderArrivedTitle, body: subtitle(l, t.serviceName));

  /// `assignment_deadline_soon` eslatmasi: "Javob uchun N daqiqa qoldi".
  static LiveAlert soon(AppLocalizations l, DeadlineTarget t, int minutes) =>
      LiveAlert(title: l.newOrderSoonTitle(minutes), body: subtitle(l, t.serviceName));

  /// Halqa boshi. Server oynasi ([minutes], `seller_response_minutes`)
  /// ma'lum bo'lsa — muddat − oyna. Aks holda buyurtma yaratilgan vaqt, lekin
  /// muddatdan [window] dan oldin emas — qayta biriktirilgan yoki ish
  /// vaqtidan tashqari kelgan buyurtmada halqa boshidanoq deyarli bo'sh
  /// ko'rinmasin. Yaratilgan vaqt yo'q yoki muddatdan keyin bo'lsa —
  /// muddat − [window].
  static DateTime windowStart(DateTime deadline, DateTime? createdAt, {int? minutes}) {
    if (minutes != null && minutes > 0) return deadline.subtract(Duration(minutes: minutes));
    final earliest = deadline.subtract(window);
    if (createdAt == null || !createdAt.isBefore(deadline) || createdAt.isBefore(earliest)) return earliest;
    return createdAt;
  }

  /// Ikkinchi qator: xizmat nomi ilova yozuvida (`serverTextIn` — kirill /
  /// yangi lotin), bitta qatorda, kontaktlar (telefon, e-pochta, havola)
  /// yashirilgan, [subtitleMax] belgigacha qisqartirilgan. Mijoz savoli,
  /// ismi va telefoni ishlatilmaydi: ekran qulfini har kim ko'radi.
  static String subtitle(AppLocalizations l, String serviceName) {
    final line = maskContacts(serverTextIn(l, serviceName).replaceAll(_spaces, ' ').trim());
    return line.isEmpty ? '' : _clip(line);
  }

  static String _clip(String s) {
    final runes = s.runes;
    if (runes.length <= subtitleMax) return s;
    return '${String.fromCharCodes(runes.take(subtitleMax - 1)).trimRight()}…';
  }
}
