/// Mijoz buyurtmasining Live Activity'si (iOS: Dynamic Island va ekran qulfi,
/// tur `order`) — matnlar, vaqtlar va tugmalar. Sof funksiyalar: kontekst
/// kerak emas (`lookupAppLocalizations` bilan ham ishlaydi).
///
/// Holat faqat backend maydonlaridan ([OrderCase]): mutaxassis javobi sanog'i
/// — `acceptance_deadline_at` (oyna — `seller_response_minutes`), tanlov —
/// `resolution.offer.deadline_at`, baholash — baholash oynasi, ish —
/// `expected_completed_at`. O'zimiz muddat qo'ymaymiz.
///
/// Ekran qulfini telefonni olgan har kim ko'radi: faqat holat, xizmat nomi,
/// mutaxassis ismi (kontaktsiz) va vaqt. Mijoz izohi, telefon va summa
/// yozilmaydi.
library;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';

/// Buyurtma orolining umumiy qiymatlari.
abstract final class OrderLive {
  /// Bir nechta Live Activity bo'lsa, ustunligi (qo'ng'iroq — 100, Tezkor
  /// advokat — 80).
  static const relevance = 75.0;

  /// Ish muddati sanog'i shundan kam qolganda ko'rsatiladi (iOS Live
  /// Activity'ni ko'pi bilan 8 soat faol ushlaydi).
  static const workWindow = Duration(hours: 8);

  /// Yakuniy holat ekran qulfida qancha turadi.
  static const doneDismiss = Duration(minutes: 5);
  static const cancelledDismiss = Duration(minutes: 2);

  /// Ikkinchi qator uzunligi (belgilarda): ActivityKit holati 4 KB dan oshmasin.
  static const subtitleMax = 80;

  /// Orol tanlash tartibi (kichigi ustun): mijozdan amal kutilayotgani oldin.
  static const priorityChoose = 0;
  static const priorityRate = 1;
  static const priorityAwaiting = 2;
  static const priorityWorking = 3;

  /// Yangi orol ochmaydigan (faqat ochig'i yangilanadigan) holatlar.
  static const priorityKeep = 9;

  /// Qadamlar: 0 — so'rov, 1 — qabul, 2 — jarayonda, 3 — natija.
  static const stepAccept = 1;
  static const stepWork = 2;
  static const stepResult = 3;
}

/// Buyurtmaning orol ko'rinishi: holat ([content]), "muddat o'tdi" vaqti
/// ([staleAt] — o'tsa native [LiveHeader.staleText] ni ko'rsatadi), tugmalar
/// va shu buyurtma uchun yangi orol ochish mumkinmi ([opens]).
class OrderLiveView {
  const OrderLiveView({
    required this.orderId,
    required this.content,
    this.staleAt,
    this.actions = const [],
    this.opens = false,
    this.priority = OrderLive.priorityKeep,
    this.changesAt,
  });

  final String orderId;
  final LiveContent content;

  /// Faqat mutaxassis javobi muddatida: o'tsa — "Boshqa mutaxassis tanlanmoqda".
  final DateTime? staleAt;

  /// Sarlavha tugmalari ([LiveHeader.actions]); o'zgarsa orol qayta yaratiladi.
  final List<LiveAction> actions;

  /// Yangi orol ochishga arziydi: sanoq bor yoki mijozdan amal kutilmoqda.
  /// Qolganlari faqat ochiq orolni yangilaydi.
  final bool opens;
  final int priority;

  /// Vaqt o'tishi bilan holat o'zgaradigan payt (muddat, baholash oynasi
  /// tugashi, ish sanog'i boshlanishi) — shunda qayta tekshiriladi.
  final DateTime? changesAt;

  bool get finished => content.phase == OrderLivePhase.done || content.phase == OrderLivePhase.cancelled;

  /// Yakuniy holat ekran qulfida qancha turadi.
  Duration get dismissAfter =>
      content.phase == OrderLivePhase.cancelled ? OrderLive.cancelledDismiss : OrderLive.doneDismiss;
}

/// Live Activity'ning o'zgarmas qismi (ochilganda bir marta beriladi; til yoki
/// tugmalar o'zgarsa orol qayta yaratiladi).
LiveHeader orderLiveHeader(AppLocalizations l, String orderId, {List<LiveAction> actions = const []}) => LiveHeader(
  kind: LiveKind.order,
  refId: orderId,
  appName: l.commonAppName,
  headline: l.orderLiveHeadline,
  steps: [l.orderLiveStepRequest, l.orderLiveStepAccepted, l.orderLiveStepWork, l.orderLiveStepResult],
  route: Routes.order(orderId),
  staleText: l.orderLiveReassigning,
  actions: actions,
);

/// "Chatni ochish": chat sahifasi Live Activity sahifalari ro'yxatida
/// ([isLiveRoute]) bo'lsa — to'g'ridan-to'g'ri chat, aks holda buyurtma
/// sahifasi (u yerda asosiy amal — "Chatni ochish").
LiveAction orderLiveChatAction(AppLocalizations l, MarketOrder o) {
  final chat = Routes.clientChat(o.roomId);
  return LiveAction(label: l.orderLiveOpenChat, route: isLiveRoute(chat) ? chat : Routes.order(o.id));
}

/// Buyurtma → orol ko'rinishi. null — orol kerak emas (so'rov bosqichi yoki
/// ilovada ko'rsatilmaydigan buyurtma: orol mutaxassis javobidan boshlanadi).
OrderLiveView? orderLiveView(AppLocalizations l, MarketOrder o, {required DateTime now}) {
  if (o.id.isEmpty || !OrderCase.shown(o)) return null;
  final c = OrderCase.of(o);
  final service = orderLiveSubtitle(l, o.title);
  final name = _safeName(c.seller);
  final chat = c.chat ? [orderLiveChatAction(l, o)] : const <LiveAction>[];

  OrderLiveView view(
    LiveContent content, {
    DateTime? staleAt,
    List<LiveAction> actions = const [],
    bool opens = false,
    int priority = OrderLive.priorityKeep,
    DateTime? changesAt,
  }) => OrderLiveView(
    orderId: o.id,
    content: content,
    staleAt: staleAt,
    actions: actions,
    opens: opens,
    priority: priority,
    changesAt: changesAt,
  );

  switch (c.kind) {
    case OrderCaseKind.request:
      return null;
    case OrderCaseKind.awaiting:
      final deadline = c.deadline;
      if (deadline == null) {
        return view(
          LiveContent(
            phase: OrderLivePhase.awaiting,
            title: l.orderLiveAwaiting,
            subtitle: service,
            step: OrderLive.stepAccept,
          ),
        );
      }
      if (!deadline.isAfter(now)) {
        // Muddat o'tdi, backend hali yangilamagan: Tezkor Himoya davom ettiradi.
        return view(
          LiveContent(
            phase: OrderLivePhase.awaiting,
            title: l.orderLiveReassigning,
            subtitle: service,
            step: OrderLive.stepAccept,
          ),
          staleAt: deadline,
        );
      }
      return view(
        LiveContent(
          phase: OrderLivePhase.awaiting,
          title: l.orderLiveAwaiting,
          subtitle: service,
          startedAt: deadline.subtract(c.window ?? OrderCase.acceptWindow),
          endsAt: deadline,
          step: OrderLive.stepAccept,
          timerLabel: l.orderLiveLeft,
        ),
        staleAt: deadline,
        opens: true,
        priority: OrderLive.priorityAwaiting,
        changesAt: deadline,
      );
    case OrderCaseKind.choose:
      final deadline = c.deadline;
      if (deadline != null && !deadline.isAfter(now)) {
        return view(
          LiveContent(
            phase: OrderLivePhase.choose,
            title: l.orderLiveChooseOver,
            subtitle: l.orderLiveChooseOverHint,
            step: OrderLive.stepAccept,
          ),
        );
      }
      final ahead = deadline != null;
      return view(
        LiveContent(
          phase: OrderLivePhase.choose,
          title: l.orderLiveChoose,
          subtitle: l.orderLiveChooseHint,
          startedAt: ahead ? deadline.subtract(c.window ?? OrderCase.chooseWindow) : null,
          endsAt: deadline,
          step: OrderLive.stepAccept,
          timerLabel: ahead ? l.orderLiveLeft : '',
        ),
        opens: ahead,
        priority: OrderLive.priorityChoose,
        changesAt: deadline,
      );
    case OrderCaseKind.resolving:
      return view(
        LiveContent(
          phase: OrderLivePhase.awaiting,
          title: l.orderLiveResolving,
          subtitle: service,
          step: OrderLive.stepAccept,
        ),
      );
    case OrderCaseKind.starting:
      return view(
        LiveContent(
          phase: OrderLivePhase.accepted,
          title: l.orderLiveAccepted,
          subtitle: name.isNotEmpty ? orderLiveLine(l.orderLiveStartingWith(name)) : l.orderLiveStarting,
          person: name,
          step: OrderLive.stepWork,
        ),
        actions: chat,
      );
    case OrderCaseKind.working:
      return _working(l, o, now: now, service: service, name: name, chat: chat);
    case OrderCaseKind.review:
      return view(
        LiveContent(
          phase: OrderLivePhase.review,
          title: l.orderLiveReview,
          subtitle: service,
          person: name,
          step: OrderLive.stepWork,
        ),
        actions: chat,
      );
    case OrderCaseKind.done:
      final until = c.deadline;
      if (until != null && until.isAfter(now)) {
        return view(
          LiveContent(
            phase: OrderLivePhase.rate,
            title: l.orderLiveRate,
            // Bitta qatorga sig'sin (ekran qulfida tugma qatori bilan) — faqat xizmat nomi.
            subtitle: service,
            startedAt: until.subtract(c.window ?? OrderCase.rateWindow),
            endsAt: until,
            step: OrderLive.stepResult,
            timerLabel: l.orderLiveLeft,
          ),
          actions: [LiveAction(label: l.orderLiveRateAction, route: Routes.order(o.id))],
          opens: true,
          priority: OrderLive.priorityRate,
          changesAt: until,
        );
      }
      return view(
        LiveContent(phase: OrderLivePhase.done, title: l.orderLiveDone, subtitle: service, step: OrderLive.stepResult),
      );
    case OrderCaseKind.rated:
      return view(
        LiveContent(phase: OrderLivePhase.done, title: l.orderLiveDone, subtitle: service, step: OrderLive.stepResult),
      );
    case OrderCaseKind.cancelled:
      return view(LiveContent(phase: OrderLivePhase.cancelled, title: l.orderLiveCancelled, subtitle: service));
  }
}

/// Ish jarayonda: topshirish muddati [OrderLive.workWindow] dan kam qolganda
/// sanoq (yangi orol ham), aks holda — sanoqsiz (faqat ochiq orol). Ish
/// vaqtincha to'xtatilgan bo'lsa — sanoqsiz.
OrderLiveView _working(
  AppLocalizations l,
  MarketOrder o, {
  required DateTime now,
  required String service,
  required String name,
  required List<LiveAction> chat,
}) {
  if (o.paused) {
    return OrderLiveView(
      orderId: o.id,
      content: LiveContent(
        phase: OrderLivePhase.working,
        title: l.orderLivePaused,
        subtitle: service,
        person: name,
        step: OrderLive.stepWork,
      ),
      actions: chat,
    );
  }
  final due = o.deadlinePaused ? null : o.expectedCompletedAt;
  final left = due?.difference(now);
  final counting = due != null && left! > Duration.zero && left <= OrderLive.workWindow;
  return OrderLiveView(
    orderId: o.id,
    content: LiveContent(
      phase: OrderLivePhase.working,
      title: l.orderLiveWorking,
      subtitle: service,
      person: name,
      endsAt: counting ? due : null,
      step: OrderLive.stepWork,
      timerLabel: counting ? l.orderLiveDueLeft : '',
    ),
    actions: chat,
    opens: counting,
    priority: OrderLive.priorityWorking,
    // Sanoq boshlanadigan (muddatga 8 soat qolgan) yoki tugaydigan payt.
    changesAt: due == null || left! <= Duration.zero ? null : (counting ? due : due.subtract(OrderLive.workWindow)),
  );
}

/// Yangilanishda e'tibor tortish: faqat holat OLDINGA siljiganda (tanlov
/// kerak bo'ldi, mutaxassis qabul qildi, ish boshlandi, baholash, yakun).
/// Birinchi ko'rsatishda ([previousPhase] null), takrorda, orqaga qaytishda
/// va bekor qilinganda — yo'q.
LiveAlert? orderLiveAlert(String? previousPhase, LiveContent next) {
  final from = _rank[previousPhase];
  final to = _rank[next.phase];
  if (from == null || to == null || to <= from) return null;
  return LiveAlert(title: next.title, body: next.subtitle);
}

/// Oldinga siljish tartibi (bekor qilish bu qatorda emas). Baholash oynasi
/// yopilib "yakunlandi" bo'lishi — siljish emas.
const _rank = {
  OrderLivePhase.awaiting: 0,
  OrderLivePhase.choose: 1,
  OrderLivePhase.accepted: 2,
  OrderLivePhase.working: 3,
  OrderLivePhase.review: 3,
  OrderLivePhase.rate: 4,
  OrderLivePhase.done: 4,
};

/// [c] ga "yana N ta buyurtma" ("+N") qo'shiladi.
LiveContent orderLiveWithCount(AppLocalizations l, LiveContent c, int count) {
  final n = count < 0 ? 0 : count;
  return LiveContent(
    phase: c.phase,
    title: c.title,
    subtitle: c.subtitle,
    badge: c.badge,
    person: c.person,
    startedAt: c.startedAt,
    endsAt: c.endsAt,
    step: c.step,
    muted: c.muted,
    video: c.video,
    count: n,
    timerLabel: c.timerLabel,
    countLabel: n > 0 ? l.orderLiveMore(n) : '',
    pausedAt: c.pausedAt,
  );
}

final _spaces = RegExp(r'\s+');

/// Ikkinchi qator uchun backend matni (xizmat nomi): ilova yozuvida
/// (`serverTextIn` — kirill / yangi lotin), so'ng [orderLiveLine].
String orderLiveSubtitle(AppLocalizations l, String text) => orderLiveLine(serverTextIn(l, text));

/// Bitta qator: bo'shliqlar yig'iladi, kontaktlar yashiriladi,
/// [OrderLive.subtitleMax] belgigacha — so'z chegarasida ("…" qo'yilmaydi).
/// Ism va ilova matni o'girilmaydi (faqat [orderLiveSubtitle] o'giradi).
String orderLiveLine(String text) {
  final line = maskContacts(text.replaceAll(_spaces, ' ').trim());
  final runes = line.runes.toList();
  if (runes.length <= OrderLive.subtitleMax) return line;
  final cut = String.fromCharCodes(runes.take(OrderLive.subtitleMax));
  final space = cut.lastIndexOf(' ');
  return (space > OrderLive.subtitleMax ~/ 2 ? cut.substring(0, space) : cut).trimRight();
}

/// Ism ekran qulfiga faqat kontaktsiz bo'lsa chiqadi (ism o'rnida telefon
/// kelib qolsa ham ko'rinmasin).
String _safeName(String raw) {
  final name = raw.trim();
  return name.isEmpty || hasContactDetails(name) ? '' : name;
}
