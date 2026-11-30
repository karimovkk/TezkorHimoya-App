import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Javob kutayotgan ishning manbai — kartada yoziladi (ma'nosi farq qiladi).
enum AnswerSource {
  /// "Sizga yuborildi": marketplace buyurtmasi aynan sizga biriktirilgan —
  /// javobsiz qolsa operatorga o'tadi va reyting pasayadi.
  assignment,

  /// "Taklif": mos mijoz so'rovi, boshqa advokat ham qabul qilishi mumkin
  /// (`GET /orders`, page_id: `opportunities`).
  offer,

  /// "Hujjat so'rovi": navbatchilar navbati, birinchi olgan bajaradi (page_id:
  /// `lawyer_document_requests`).
  document,
}

/// "Javob kutilmoqda" navbatidagi bitta ish — bir nechta manbadan bitta
/// yozuvga yig'ilgan (ma'lumoti eng to'liq manba ustun: marketplace
/// buyurtmasi → taklif → kabinet). Ekranda: [title] — katalog nomi
/// (`serverText` bilan), [question] — mijozning o'z so'zlari (o'girilmaydi).
@immutable
class AnswerItem {
  const AnswerItem({
    required this.id,
    required this.source,
    this.title = '',
    this.question = '',
    this.clientName = '',
    this.channel = '',
    this.speedLabel = '',
    this.region = '',
    this.createdAt,
    this.deadlineAt,
    this.outcome,
    this.order,
    this.offer,
    this.cabinet,
    this.doc,
  });

  /// Buyurtma id (hujjat so'rovida — yozuv id).
  final String id;
  final AnswerSource source;

  /// Xizmat (yoki hujjat) nomi — katalog matni.
  final String title;

  /// Mijoz savoli, izohi yoki ehtiyoji ('' — yo'q).
  final String question;

  final String clientName;

  /// Bog'lanish kanali kodi (`chat`, `audio`, `video`, `meeting`; '' — yo'q).
  final String channel;

  /// Bog'lanish tezligi (server matni, masalan "1 soat ichida").
  final String speedLabel;

  /// Hudud kaliti yoki matni.
  final String region;
  final DateTime? createdAt;

  /// Javob muddati — faqat backenddan (`acceptance_deadline_at` →
  /// `details.acceptance_deadline_at` → `confirmation_deadline_at`); o'zimiz
  /// qo'ymaymiz. null — muddatsiz.
  final DateTime? deadlineAt;

  /// Javob berilgan bo'lsa — natijasi ([answerProvider]); null — kutilmoqda.
  final AnswerOutcome? outcome;

  final SellerOrder? order;
  final OpenOffer? offer;
  final CabinetOrder? cabinet;
  final DocPoolItem? doc;

  /// Hali javob berilmagan.
  bool get waiting => outcome == null;

  /// Javob muddati [now] da o'tganmi.
  bool overdueAt(DateTime now) => deadlineAt != null && !deadlineAt!.isAfter(now);

  /// Bosilganda: marketplace biriktirishi — buyurtma sahifasi, taklif — taklif
  /// sahifasi, hujjat so'rovi — "Hujjat so'rovlari" (olingach yozuv sahifasi).
  String get route => switch (source) {
    AnswerSource.assignment => Routes.sellerOrder(id),
    AnswerSource.offer => Routes.sellerOffer(id),
    AnswerSource.document => Routes.sellerDocumentsList,
  };

  /// Muddat oynasi taxmini ([createdAt] dan muddatgacha) shundan uzun bo'lsa —
  /// ishonchsiz (masalan, kechikkan biriktirishda yaratilgan vaqt eski):
  /// halqa chizilmaydi, sanoq baribir yuradi.
  static const maxInferredWindow = Duration(hours: 3);

  /// Javob oynasi, daqiqada (`seller_response_minutes`): kabinet qatoridan
  /// (2026-11-21: har yangi buyurtmada), bo'lmasa buyurtmaning o'zidan.
  int? get responseMinutes => cabinet?.responseMinutes ?? order?.responseMinutes;

  /// Halqa: qolgan vaqt ulushi (1 — to'liq, 0 — tugadi). Oyna — [window]
  /// (masalan, ish vaqtidagi javob muddati), bo'lmasa backend aytgan javob
  /// oynasi ([responseMinutes]), bo'lmasa yaratilgandan muddatgacha. null —
  /// oyna noma'lum (halqa yo'q, o'zimiz 30 daqiqa qo'ymaymiz).
  double? ringAt(DateTime now, {Duration? window}) {
    final d = deadlineAt;
    if (d == null) return null;
    final left = d.difference(now);
    if (left <= Duration.zero) return 0;
    final minutes = responseMinutes;
    var w = window ?? (minutes != null && minutes > 0 ? Duration(minutes: minutes) : null);
    if (w == null) {
      final c = createdAt;
      if (c == null) return null;
      w = d.difference(c);
      if (w > maxInferredWindow) return null;
    }
    if (w <= Duration.zero) return null;
    return (left.inMilliseconds / w.inMilliseconds).clamp(0.0, 1.0).toDouble();
  }

  AnswerItem withOutcome(AnswerOutcome? o) => AnswerItem(
    id: id,
    source: source,
    title: title,
    question: question,
    clientName: clientName,
    channel: channel,
    speedLabel: speedLabel,
    region: region,
    createdAt: createdAt,
    deadlineAt: deadlineAt,
    outcome: o,
    order: order,
    offer: offer,
    cabinet: cabinet,
    doc: doc,
  );
}

/// Marketplace buyurtmasi javob kutyaptimi (buyurtma sahifasidagi qabul/rad
/// paneli shartining o'zi: `SellerOrderView.showAssignment`).
bool awaitsAnswer(SellerOrder o) => SellerOrderView(o).showAssignment;

/// Bitta "Javob kutilmoqda" navbati (sof funksiya): marketplace biriktirishlari
/// ([orders] — faqat [awaitsAnswer]; javob kutmayotgani boshqa manbadan ham
/// qo'shilmaydi), takliflar ([offers]), kabinetdagi yangi
/// buyurtmalar ([cabinet]) va hujjat so'rovlari ([docs] — rol siyosati ochsa,
/// faqat olish mumkinlari) — id bo'yicha BIR MARTADAN (bitta biriktirish ikki
/// joyda chiqmaydi va ikki marta sanalmaydi).
///
/// Tartib ([now] bo'yicha): avval javob berish mumkinlari (muddati o'tmagan,
/// muddat bo'yicha — yaqini birinchi, muddatsizlari keyin), so'ng muddati
/// o'tib, hali ro'yxatda turganlari, eng oxirida javob berilganlari; teng
/// bo'lsa — kelish tartibida.
///
/// [answers] — javob natijalari ([AnswerState]): boshqasi olgani (409)
/// navbatdan chiqadi; qolganlari natijasi bilan faqat [answeredGrace]
/// davomida turadi (javob vaqti noma'lum bo'lsa — turadi). Boshqa muddatga
/// berilgan javob (buyurtma qaytadan javob kutyapti) qo'llanmaydi.
///
/// Qaytarib olingan buyurtma ([AnswerState.isRevoked], 2026-11-21) navbatga
/// kirmaydi — kabinetdagi eskirgan `new_orders` qatori yoki ro'yxat hali
/// yangilanmagan bo'lsa ham ("Yangi", bosh sahifadagi karta, nishon).
List<AnswerItem> buildAnswerQueue({
  Iterable<SellerOrder> orders = const [],
  Iterable<OpenOffer> offers = const [],
  Iterable<CabinetOrder> cabinet = const [],
  Iterable<DocPoolItem> docs = const [],
  AnswerState answers = const AnswerState(),
  DateTime? now,
}) {
  final at = now ?? DateTime.now().toUtc();
  // Kalit tartibi = kelish tartibi (Map qo'shilish tartibini saqlaydi).
  final byOrder = <String, ({SellerOrder? order, OpenOffer? offer, CabinetOrder? cabinet})>{};
  void put(String id, {SellerOrder? order, OpenOffer? offer, CabinetOrder? cabinet}) {
    if (id.isEmpty) return;
    final prev = byOrder[id];
    byOrder[id] = (order: prev?.order ?? order, offer: prev?.offer ?? offer, cabinet: prev?.cabinet ?? cabinet);
  }

  // Sotuvchi ro'yxatida bor, lekin endi javob kutmayotgan buyurtma (qabul
  // qilingan, tasdiqlangan…) — `GET /orders` yoki kabinetdagi eskirgan qatori
  // navbatga qaytmaydi.
  final settled = <String>{};
  for (final o in orders) {
    if (awaitsAnswer(o)) {
      put(o.id, order: o);
    } else {
      settled.add(o.id);
    }
  }
  for (final o in offers) {
    if (!settled.contains(o.id)) put(o.id, offer: o);
  }
  for (final o in cabinet) {
    if (!settled.contains(o.id)) put(o.id, cabinet: o);
  }

  final rows = <AnswerItem>[
    for (final MapEntry(key: id, value: r) in byOrder.entries) _merge(id, r.order, r.offer, r.cabinet),
    for (final d in _uniqueDocs(docs)) _doc(d),
  ];
  final kept = <AnswerItem>[];
  for (final r in rows) {
    if (r.source != AnswerSource.document && answers.isRevoked(r.id, deadline: r.deadlineAt)) continue;
    final key = _outcomeKey(r);
    final outcome = answers.outcomeOf(key, deadline: r.deadlineAt);
    if (outcome == AnswerOutcome.taken) continue;
    if (outcome != null) {
      final when = answers.answeredAt[key];
      if (when != null && at.difference(when) >= answeredGrace) continue;
    }
    kept.add(r.withOutcome(outcome));
  }
  return byAnswerOrder(kept, at);
}

/// Navbat tartibi [now] da: javob berish mumkinlari (0), muddati o'tganlari
/// (1), javob berilganlari (2); har guruh ichida javob muddati bo'yicha —
/// yaqini birinchi, muddatsizlari oxirida; teng bo'lsa — kirish tartibi.
List<AnswerItem> byAnswerOrder(Iterable<AnswerItem> items, DateTime now) {
  int rank(AnswerItem i) => i.outcome != null ? 2 : (i.overdueAt(now) ? 1 : 0);
  final rows = items.indexed.toList()
    ..sort((a, b) {
      final r = rank(a.$2).compareTo(rank(b.$2));
      if (r != 0) return r;
      final x = a.$2.deadlineAt;
      final y = b.$2.deadlineAt;
      final c = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : x.compareTo(y));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final (_, i) in rows) i];
}

/// Javob muddati bo'yicha: yaqini birinchi, muddatsizlari oxirida, teng
/// bo'lsa — kirish tartibi saqlanadi.
List<AnswerItem> byDeadline(Iterable<AnswerItem> items) {
  final rows = items.indexed.toList()
    ..sort((a, b) {
      final x = a.$2.deadlineAt;
      final y = b.$2.deadlineAt;
      final c = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : x.compareTo(y));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final (_, i) in rows) i];
}

// Hujjat so'rovi javob emas, "olish" — natijalar jadvalidagi kalit boshqacha.
String _outcomeKey(AnswerItem i) => i.source == AnswerSource.document ? 'doc:${i.id}' : i.id;

Iterable<DocPoolItem> _uniqueDocs(Iterable<DocPoolItem> docs) {
  final seen = <String>{};
  return docs.where((d) => d.id.isNotEmpty && d.canClaim && seen.add(d.id));
}

AnswerItem _merge(String id, SellerOrder? order, OpenOffer? offer, CabinetOrder? cabinet) {
  final marketplace = order != null || (offer?.isMarketplace ?? false) || cabinet?.source == 'marketplace';
  String first(Iterable<String?> values) =>
      values.firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => '') ?? '';
  final offerTitle = (offer?.serviceName.isNotEmpty ?? false) ? offer!.serviceName : offer?.title;
  final cabinetTitle = (cabinet?.serviceName.isNotEmpty ?? false) ? cabinet!.serviceName : cabinet?.title;
  // Taklif va kabinetda `title` — mijoz savoli (bo'lsa); xizmat nomidan farq qilsagina savol.
  final offerQuestion = (offer != null && offer.serviceName.isNotEmpty && offer.title != offer.serviceName)
      ? offer.title
      : null;
  final cabinetQuestion = (cabinet != null && cabinet.serviceName.isNotEmpty && cabinet.title != cabinet.serviceName)
      ? cabinet.title
      : null;
  return AnswerItem(
    id: id,
    source: marketplace ? AnswerSource.assignment : AnswerSource.offer,
    title: first([order?.title, offerTitle, cabinetTitle]),
    question: first([order?.note, offerQuestion, cabinetQuestion]),
    clientName: order?.clientName ?? '',
    channel: order?.preferredChannel ?? '',
    speedLabel: order?.contactSpeedLabel ?? '',
    region: first([offer?.region, cabinet?.region]),
    createdAt: order?.createdAt ?? offer?.createdAt ?? cabinet?.createdAt,
    deadlineAt: order?.assignmentDeadlineAt ?? offer?.deadlineAt ?? cabinet?.deadlineAt,
    order: order,
    offer: offer,
    cabinet: cabinet,
  );
}

AnswerItem _doc(DocPoolItem d) => AnswerItem(
  id: d.id,
  source: AnswerSource.document,
  title: d.title.isNotEmpty ? d.title : d.requestedDocumentType,
  question: d.need,
  clientName: d.clientName,
  createdAt: d.createdAt,
  doc: d,
);

/// Ekrandagi navbat: [items] va manbalarning yuklanish holati.
@immutable
class AnswerQueue {
  const AnswerQueue({required this.items, this.loading = false, this.error, this.at});

  static const empty = AnswerQueue(items: []);

  /// Navbat tartibida ([byAnswerOrder]).
  final List<AnswerItem> items;

  /// Manbalardan biri hali birinchi marta yuklanmoqda (bo'sh holat ko'rsatilmaydi).
  final bool loading;

  /// Birinchi yuklash xatosi (ro'yxat bo'sh bo'lsa — "Qayta urinish").
  final Object? error;

  /// Navbat qurilgan vaqt (muddati o'tganini aniqlash uchun; null — hozir).
  final DateTime? at;

  /// Hali javob berilmaganlari (muddati o'tganlari ham).
  List<AnswerItem> get waiting => [
    for (final i in items)
      if (i.waiting) i,
  ];

  /// Javob berish mumkinlari: javob berilmagan va muddati o'tmagan —
  /// "Yangi · N", "Buyurtmalar" nishoni va bosh sahifadagi son.
  List<AnswerItem> get pending {
    final now = at ?? DateTime.now().toUtc();
    return [
      for (final i in items)
        if (i.waiting && !i.overdueAt(now)) i,
    ];
  }

  /// Bosh sahifadagi BITTA karta: javob berish mumkinlarining birinchisi
  /// (muddati eng yaqini); bunday yo'q bo'lsa — hozirgina javob berilgani
  /// (natijasi [answeredGrace] davomida ko'rinadi). Muddati o'tib, hali
  /// ro'yxatda turgani bosh sahifada chiqmaydi (javob berib bo'lmaydi).
  AnswerItem? get headline => pending.firstOrNull ?? items.where((i) => i.outcome != null).firstOrNull;
}

/// Navbat qayerda ko'rsatiladi. 2026-11-21 (v3 "A") dan hujjat so'rovlari
/// alohida "Hujjat so'rovlari" sahifasida: bosh sahifa ham, Buyurtmalar tabi
/// ("Yangi") ham [home] ni o'qiydi — biriktirishlar va takliflar, hujjat
/// so'rovlarisiz (hujjat navbati so'ralmaydi). [inbox] — hujjat so'rovlari
/// bilan (eski "So'rovlar" qutisi; ekranlarda ishlatilmaydi).
enum AnswerQueueScope { home, inbox }

/// Ko'rinadigan navbat — bosh sahifa va Buyurtmalar tabi bitta qoidani o'qiydi.
/// Darvozalar: tasdiqlanmagan hisobda bo'sh va hech narsa so'ralmaydi;
/// takliflar faqat `opportunities` ochiq va `accept_orders` bo'lsa
/// ([visibleWorkSections]; `opportunities` yopiq bo'lsa kabinetdagi taklif
/// qatorlari ham chiqmaydi); hujjat so'rovlari faqat Buyurtmalarda va
/// `lawyer_document_requests` ochiq bo'lsa; marketplace biriktirishlari hamma
/// tasdiqlangan sotuvchida; kabinetdagi yangi buyurtmalar — sessiyadan (so'rovsiz).
final answerQueueProvider = Provider.autoDispose.family<AnswerQueue, AnswerQueueScope>((ref, scope) {
  final gate = ref.watch(
    sessionProvider.select((s) {
      final sections = visibleWorkSections(s);
      return (
        open: s.isSeller && !s.sellerLimited,
        offers: sections.contains(WorkSection.offers),
        docs: sections.contains(WorkSection.documents),
        // Takliflar sahifasi rol siyosatida yopiq: kabinetdagi taklif qatori ham
        // ko'rsatilmaydi (ochib bo'lmaydi; "qabul yopiq" sababi unga mos emas).
        opportunities: !s.policy.hides(PageIds.opportunities),
      );
    }),
  );
  if (!gate.open) return AnswerQueue.empty;
  final orders = ref.watch(sellerOrdersProvider);
  final offers = gate.offers ? ref.watch(offersProvider) : null;
  final docs = scope == AnswerQueueScope.inbox && gate.docs ? ref.watch(docPoolProvider) : null;
  final cabinet = ref.watch(sessionCabinetProvider);
  final answers = ref.watch(answerProvider);
  final sources = <AsyncValue<Object>>[orders, ?offers, ?docs];
  final now = DateTime.now().toUtc();
  final built = buildAnswerQueue(
    orders: orders.value?.items ?? const [],
    offers: offers?.value?.visible ?? const [],
    cabinet: cabinet?.newOrders ?? const [],
    // Olingan va boshqasi olganlari ro'yxatda yo'q (`DocPoolState.visible`).
    docs: docs?.value?.visible ?? const [],
    answers: answers,
    now: now,
  );
  final items = gate.opportunities
      ? built
      : [
          for (final i in built)
            if (i.source != AnswerSource.offer) i,
        ];
  // Javob berilgan karta [answeredGrace] o'tgach navbatdan chiqadi — o'sha
  // paytda navbat qayta quriladi (boshqa o'zgarish bo'lmasa ham).
  DateTime? until;
  for (final i in items) {
    final when = i.outcome == null ? null : answers.answeredAt[_outcomeKey(i)];
    if (when == null) continue;
    final end = when.add(answeredGrace);
    if (until == null || end.isBefore(until)) until = end;
  }
  if (until != null) {
    final timer = Timer(until.difference(now) + const Duration(milliseconds: 50), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return AnswerQueue(
    items: items,
    loading: sources.any((s) => s.isLoading && !s.hasValue),
    error: sources.where((s) => s.hasError && !s.hasValue).map((s) => s.error).firstOrNull,
    at: now,
  );
});

/// "Javob kutayotgan yangi buyurtmalar" soni — BITTA manba: "Buyurtmalar"
/// nishoni, bosh sahifadagi "Yangi buyurtmalar · N" va to'rdagi karta,
/// Buyurtmalardagi "Yangi · N". Navbat ([answerQueueProvider]) yuklangach —
/// javob berish mumkinlari ([AnswerQueue.pending]: takliflar va `GET /orders`
/// biriktirishlari bilan, muddati o'tganlarsiz); yuklanguncha (yoki o'qilmasa)
/// — kabinetdagi son (`SellerAccess.pendingAnswerCount`). Javob muddati Live
/// Activity'si o'z manbasida qoladi (kabinet).
final pendingAnswerCountProvider = Provider.autoDispose<int>((ref) {
  final cabinet = ref.watch(
    sessionProvider.select((s) => (loaded: s.seller != null, count: s.seller?.pendingAnswerCount ?? 0)),
  );
  // Kabinet hali o'qilmagan (hisob tasdiqlanganmi — noma'lum): ro'yxatlar so'ralmaydi.
  if (!cabinet.loaded) return cabinet.count;
  final queue = ref.watch(answerQueueProvider(AnswerQueueScope.home));
  if (queue.loading || (queue.error != null && queue.items.isEmpty)) {
    // Kabinet soni — qaytarib olinganlar (kabinet hali yangilanmagan) ayrilib.
    final answers = ref.watch(answerProvider);
    if (answers.revoked.isEmpty) return cabinet.count;
    final gone = (ref.watch(sessionCabinetProvider)?.newOrders ?? const <CabinetOrder>[])
        .where((o) => answers.isRevoked(o.id, deadline: o.deadlineAt))
        .length;
    return cabinet.count - gone < 0 ? 0 : cabinet.count - gone;
  }
  return queue.pending.length;
});
