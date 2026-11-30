import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_data.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_live.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_target.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_signal.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/waiting_orders.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

export 'package:tezkor_himoya_app/features/seller/logic/work/waiting_orders.dart' show refreshWaitingOrders;

/// Javob muddati Live Activity'si (iOS: Dynamic Island va ekran qulfi) —
/// javob kutayotgan, muddati eng yaqin buyurtma uchun bitta; orol ilovadan
/// chiqilgandan keyin ham sanaydi (taymer va halqani telefonning o'zi
/// yuritadi, muddat o'tganda o'zi qizil "muddati tugadi"ga o'tadi).
///
/// `app.dart` uni `ref.listen` bilan tirik ushlab turadi; u esa yangi
/// buyurtma oynasini ([newOrderAlertProvider]) tirik ushlaydi. Holati — Live
/// Activity'si ko'rsatilayotgan buyurtma id'si (null — yo'q).
///
/// - Faqat kirgan, cheklanmagan va buyurtmaga javob bera oladigan
///   (`accept_orders`) advokat/yurist uchun ishlaydi. Mijoz, xodim va
///   chiqqan holatda hech narsa qilmaydi: kabinetni tirik ushlamaydi, so'rov
///   yubormaydi, Live Activity'ga tegmaydi.
/// - Manba — "Javob kutilmoqda" navbati ([answerQueueProvider]: marketplace
///   buyurtmalari, takliflar va kabinet birlashtirilgan; bosh sahifadagi
///   karta va "Buyurtmalar" nishoni bilan bitta); navbat hali o'qilmagan
///   bo'lsa — sessiyadagi kabinet.
/// - `marketplace.assignment_received` kelishi bilan orol payload'dan DARHOL
///   ochiladi (kabinetni kutmasdan — advokat shu orada ilovadan chiqib
///   ketsa ham orol qoladi), so'ng kabinet qayta o'qilib solishtiriladi;
///   tasdiqlanmagan payload [provisionalGrace] va yangi kabinetdan keyin
///   tashlanadi.
/// - `assignment_deadline_soon` — orol bir lahza kattalashadi ("Javob uchun
///   N daqiqa qoldi"). `count` — yana nechta buyurtma kutmoqda ("+N").
/// - Yakun sababi bilan (doim "Javob berildi" emas): shu ilovadagi javob
///   ([answerProvider]: qabul qilindi / rad etildi / boshqa mutaxassis oldi /
///   muddat tugadi), socket sababi (qayta biriktirildi, bekor qilindi,
///   boshqa joyda qabul qilindi) yoki muddati o'tgan; noma'lumi — "Endi javob
///   kerak emas". `reassignment_*`, `assignment_escalat*`, `order_accepted`,
///   `service_chat_opened`, `purchase_rejected` — kabinet qayta o'qiladi.
/// - Buyurtma qaytarib olindi (2026-11-21, `marketplace.assignment_revoked`):
///   belgi [answerProvider] ga qo'yiladi ([AnswerController.revoke]) va orol
///   kabinetni kutmasdan DARHOL "Buyurtma boshqa mutaxassisga o'tdi" bilan
///   yopiladi; kabinet qayta o'qiladi ([minReloadGap] bilan). O'sha buyurtma
///   yana biriktirilsa (`assignment_received`) — belgi olinadi. Ilova yopiq
///   bo'lsa orolni yopadigan push (`event: end`) hali yo'q (APNs kaliti
///   kutilmoqda) — orol faqat ilova ochiq paytda yopiladi.
/// - Ilova fondan qaytganda (o'z kuzatuvchisi bilan, `app.dart` siz) — qayta
///   tekshiriladi: fonda ochilmay qolgan orol (iOS faqat old fonda ochishga
///   ruxsat beradi) shu yerda ochiladi, kabinet [resumeReloadAfter] dan eski
///   bo'lsa qayta o'qiladi. Socket qayta ulanganda ham kabinet qayta o'qiladi
///   (yangilashlar orasi kamida [minReloadGap]).
/// - Foydalanuvchi surib yopgan yoki yakunlangan orol (o'sha muddatga) qayta
///   ochilmaydi — ilova qayta ochilganda ham (`Prefs.sellerLiveDone`,
///   muddatgacha). Yangi muddat bilan qayta biriktirilsa — yana ochiladi.
/// - Til almashsa ochiq orol qayta yaratiladi (sarlavha qismi yangilanmaydi).
/// - Ishga tushganda ilova oldin ochib qoldirgan keraksiz `deadline` Live
///   Activity'lari yopiladi.
final sellerDeadlineLiveActivityProvider = NotifierProvider<DeadlineLiveTracker, String?>(DeadlineLiveTracker.new);

/// Kuzatish sharti (sessiyadan) — tracker faqat shu o'zgarganda qayta quriladi.
typedef _Gate = ({AuthStatus status, String userId, bool seller, bool active, bool loaded});

_Gate _gateOf(SessionState s) {
  final seller = s.isSignedIn && s.isSeller;
  return (
    status: s.status,
    userId: s.user?.id ?? '',
    seller: seller,
    active: seller && canAnswerAssignments(s),
    loaded: s.seller != null,
  );
}

/// Socket payload'idan ochilgan, ro'yxatda hali ko'rinmagan buyurtma.
typedef _Provisional = ({DeadlineTarget target, DateTime at});

class DeadlineLiveTracker extends Notifier<String?> {
  DeadlineLiveTracker({DateTime Function()? now}) : _now = now ?? _utcNow;

  static DateTime _utcNow() => DateTime.now().toUtc();

  final DateTime Function() _now;

  /// Muddat taymeri biroz kechroq uradi (soat farqi bo'lsa ham muddat o'tgan bo'lsin).
  static const _slack = Duration(milliseconds: 500);

  /// Payload'dan ochilgan buyurtma ro'yxatda shuncha vaqt ko'rinmasa (va
  /// undan keyin kabinet qayta o'qilgan bo'lsa) — tashlanadi.
  static const provisionalGrace = Duration(seconds: 20);

  /// Kabinetni qayta o'qishlar orasi (hodisalar to'lqini bitta so'rov bo'lsin).
  static const minReloadGap = Duration(seconds: 2);

  /// Fondan qaytganda kabinet shundan eski bo'lsa — qayta o'qiladi.
  static const resumeReloadAfter = Duration(seconds: 15);

  /// Yakunlangan orollar muddatidan keyin ham shuncha eslab qolinadi.
  static const keepDone = Duration(hours: 1);

  _Gate? _gate;
  Locale _locale = const Locale('uz');
  CabinetData? _cabinet;

  /// Kabinet oxirgi marta (ilova ochilgandagidan keyin) yangilangan vaqt.
  DateTime? _cabinetAt;
  AnswerQueue? _queue;

  /// Live Activity'si ochilgan (yoki ochilishi kutilayotgan) buyurtma.
  DeadlineTarget? _tracked;

  /// [_tracked] uchun oxirgi yuborilgan holat; null — hali ochilmagan
  /// (`show` muvaffaqiyatsiz). Ochilgandan keyin faqat `update` (surib
  /// yopilgani qayta ochilmasin), bir xil holat qayta yuborilmaydi.
  LiveContent? _sent;

  /// [_sent] qaysi tilda yaratilgan.
  String? _sentLang;

  /// Yakunlangan buyurtmalar (javob berildi, muddati o'tdi yoki
  /// foydalanuvchi yopdi): id → o'sha paytdagi muddat. Prefs'da ham.
  final _finished = <String, DateTime?>{};
  final _provisional = <String, _Provisional>{};

  /// Socket aytgan yakun sabablari (ro'yxatdan chiqqanda ishlatiladi).
  final _causes = <String, NewOrderCause>{};

  /// Yuborilishi kerak bo'lgan eslatmalar: id → qolgan daqiqa.
  final _reminders = <String, int>{};

  /// Kelgan eslatmalar (takrorlari tashlanadi): id → qolgan daqiqa.
  final _reminded = <String, int>{};

  /// Payload'dan yangi kelganlar (ochilishda orol kattalashadi).
  final _arrivals = <String>{};
  String _userId = '';

  /// Oldingi ishga tushirishdan qolgan Live Activity'lar tekshirildi.
  bool _reconciled = false;
  Timer? _timer;

  /// Kabinetni qayta o'qish (bir nechtasi bittaga).
  Timer? _reload;
  DateTime? _reloadedAt;

  /// Qayta o'qish so'ralgan, hali bajarilmagan.
  bool _reloadWanted = false;
  Future<void> _queueRun = Future<void>.value();
  bool _queued = false;

  @override
  String? build() {
    final gate = ref.watch(sessionProvider.select(_gateOf));
    _gate = gate;
    _locale = ref.watch(localeProvider);
    // Kabinet faqat faol advokat uchun kuzatiladi (boshqalarga tirik ushlanmaydi).
    final cabinet = gate.active ? ref.watch(sessionCabinetProvider) : null;
    if (!identical(cabinet, _cabinet)) {
      if (_cabinet != null && cabinet != null) _cabinetAt = _now();
      _cabinet = cabinet;
    }
    ref.onDispose(() {
      _timer?.cancel();
      _reload?.cancel();
    });
    if (gate.active && gate.loaded) {
      ref.listen(answerQueueProvider(AnswerQueueScope.home), (_, q) {
        _queue = q;
        _schedule();
      }, fireImmediately: true);
      // Shu ilovada javob berildi — orol natija bilan darhol yopiladi.
      ref.listen(answerProvider, (_, _) => _schedule());
      // Yangi buyurtma oynasi (ovoz, «Qabul qilish / Rad etish») shu kuzatuvchi bilan tirik.
      ref.listen(newOrderAlertProvider, (_, _) {});
    } else {
      _queue = null;
    }
    if (gate.active) {
      final socket = ref.read(userSocketProvider);
      final events = socket.events.listen(_onEvent);
      final reconnects = socket.reconnected.listen((_) => _reloadSoon());
      final resumes = ref.read(appResumesProvider).listen((_) => _onResume());
      // Sozlamada Live Activity qayta yoqildi — kutayotgan muddat oroli darhol.
      final enabled = ref.read(liveActivityProvider).enablementChanges.listen((on) {
        if (on && ref.mounted) _schedule();
      });
      ref.onDispose(() {
        events.cancel();
        reconnects.cancel();
        resumes.cancel();
        enabled.cancel();
      });
    }
    // Qayta qurilishda bekor qilingan qayta o'qish (masalan, til almashdi) — yo'qolmasin.
    if (gate.active && _reloadWanted) _reloadSoon();
    if (gate.status != AuthStatus.unknown && (gate.seller || _tracked != null)) _schedule();
    return _tracked?.id;
  }

  // ── Hodisalar ──────────────────────────────────────────────────────────

  void _onEvent(Map<String, dynamic> ev) {
    final sig = NewOrderSignal.of(ev);
    if (sig == null || !ref.mounted) return;
    final id = sig.orderId;
    switch (sig.event) {
      case NewOrderEvent.assigned:
        // Qaytarib olingan buyurtma yana shu advokatga biriktirildi.
        if (id.isNotEmpty) ref.read(answerProvider.notifier).clearRevoke(id);
        // Payload'dan darhol (kabinetni kutmasdan), keyin solishtiriladi.
        final t = DeadlineTarget.fromSignal(sig);
        if (id.isNotEmpty && t.openAt(_now())) {
          _provisional[id] = (target: t, at: _now());
          // Takror (socket va bildirishnoma birga) — orol ikkinchi marta kattalashmaydi.
          if (_tracked?.id != id) _arrivals.add(id);
          _schedule();
        }
        _reloadSoon();
      case NewOrderEvent.reminder:
        final minutes = sig.minutesLeft;
        // O'sha eslatmaning takrori — bir marta.
        if (id.isNotEmpty && minutes != null && _reminded[id] != minutes) {
          _reminded[id] = minutes;
          _reminders[id] = minutes;
          _schedule();
        }
        _reloadSoon();
      case NewOrderEvent.reassigned || NewOrderEvent.settled:
        final cause = sig.cause;
        if (id.isNotEmpty && cause != null) _causes[id] = cause;
        if (id.isNotEmpty && sig.revoked) {
          // Qaytarib olindi: belgi (navbat, nishon, oyna) va orol darhol yopiladi.
          ref.read(answerProvider.notifier).revoke(id, at: sig.revokedAt, deadline: _deadlineOf(id));
          _provisional.remove(id);
          _reminders.remove(id);
          _arrivals.remove(id);
          _schedule();
        }
        _reloadSoon();
      case NewOrderEvent.refresh || NewOrderEvent.urgent || NewOrderEvent.document:
        // Navbat (buyurtmalar, takliflar) o'zi yangilanadi.
        break;
    }
  }

  void _onResume() {
    if (!ref.mounted) return;
    _schedule();
    final last = _reloadedAt;
    if (last == null || DateTime.now().difference(last) > resumeReloadAfter) _reloadSoon();
  }

  /// [id] ning hozir ma'lum javob muddati: kuzatilgan orol, payload, navbat
  /// yoki kabinet qatori (null — noma'lum).
  DateTime? _deadlineOf(String id) {
    if (_tracked?.id == id) return _tracked!.deadlineAt;
    final p = _provisional[id];
    if (p != null) return p.target.deadlineAt;
    for (final i in _queue?.items ?? const <AnswerItem>[]) {
      if (i.id == id) return i.deadlineAt;
    }
    for (final o in _cabinet?.newOrders ?? const []) {
      if (o.id == id) return o.deadlineAt;
    }
    return null;
  }

  /// Kabinetni qayta o'qish: 300 ms dan keyin, oldingisidan kamida [minReloadGap].
  void _reloadSoon() {
    _reloadWanted = true;
    if (_reload?.isActive ?? false) return;
    var wait = const Duration(milliseconds: 300);
    final last = _reloadedAt;
    if (last != null) {
      final gap = minReloadGap - DateTime.now().difference(last);
      if (gap > wait) wait = gap;
    }
    _reload = Timer(wait, () {
      _reloadWanted = false;
      _reloadedAt = DateTime.now();
      refreshWaitingOrders(ref);
    });
  }

  // ── Navbat ─────────────────────────────────────────────────────────────

  /// Navbat: bir vaqtda bitta tekshiruv; kutayotganlari bittaga qo'shiladi
  /// (u eng so'nggi sessiya va ro'yxatni o'qiydi).
  void _schedule() {
    if (_queued) return;
    _queued = true;
    _queueRun = _queueRun
        .then((_) {
          _queued = false;
          return _run();
        })
        .catchError((Object e, StackTrace st) => Zone.current.handleUncaughtError(e, st));
  }

  Future<void> _run() async {
    final gate = _gate;
    if (!ref.mounted || gate == null || gate.status == AuthStatus.unknown) return;
    final live = ref.read(liveActivityProvider);
    try {
      if (gate.userId != _userId) {
        await _close(live);
        _userId = gate.userId;
        _loadFinished();
        _reconciled = false;
        _provisional.clear();
        _causes.clear();
        _reminders.clear();
        _reminded.clear();
        _arrivals.clear();
      }
      if (!gate.active) {
        await _close(live);
        // Cheklangan (yoki buyurtma qabul qila olmaydigan) advokat: ilova oldin
        // ochib qoldirganlari ham yopiladi.
        if (gate.seller && !_reconciled) {
          _reconciled = true;
          await _endLeftovers(live);
        }
        return;
      }
      // Kabinet hali yuklanmagan — ochiqlari tegilmaydi.
      if (_cabinet != null) await _sync(live);
    } finally {
      if (ref.mounted) {
        _arm();
        state = _tracked?.id;
      }
    }
  }

  Future<void> _sync(LiveActivityService live) async {
    if (!ref.mounted) return;
    final l = lookupAppLocalizations(_locale);
    final lang = _locale.toLanguageTag();
    final now = _now();
    final answers = ref.read(answerProvider);
    final list = _targets(now);
    final byId = {for (final t in list) t.id: t};
    bool answered(DeadlineTarget t) => answers.outcomeOf(t.id, deadline: t.deadlineAt) != null;

    // 1. Kuzatilgani: javob berildi, qaytarib olindi, ro'yxatdan chiqdi yoki
    // muddati o'tdi. Qaytarib olingani — ro'yxatda (eskirgan kabinet) tursa ham.
    final t = _tracked;
    if (t != null) {
      final fresh = byId[t.id]?.mergedWith(t);
      final last = fresh ?? t;
      final outcome = answers.outcomeOf(t.id, deadline: last.deadlineAt);
      final revoked = outcome == null && answers.isRevoked(t.id, deadline: last.deadlineAt);
      if (outcome == null && !revoked && fresh != null && fresh.openAt(now)) {
        _tracked = fresh;
      } else {
        final end = _endOf(t.id, outcome, last, now);
        _tracked = null;
        _sent = null;
        _sentLang = null;
        _finish(t.id, last.deadlineAt);
        await live.end(
          LiveKind.deadline,
          t.id,
          last: DeadlineLive.ended(l, last, end),
          dismissAfter: DeadlineLive.endsFor(end),
        );
      }
    }

    // 2. Muddati eng yaqin, hali o'tmagan, javob berilmagan va qaytarib
    // olinmagan buyurtma.
    bool candidate(DeadlineTarget o) =>
        o.openAt(now) && !_isFinished(o) && !answered(o) && !answers.isRevoked(o.id, deadline: o.deadlineAt);
    final target = list.where(candidate).firstOrNull;

    // 3. Ilova oldin ochib qoldirgan keraksizlari (bir marta).
    if (!_reconciled) {
      _reconciled = true;
      await _endLeftovers(live, keep: target?.id);
    }

    // 4. Eng yaqini almashdi — eskisi darhol yopiladi.
    if (_tracked != null && _tracked!.id != target?.id) await _close(live);
    _reminders.removeWhere((id, _) => !byId.containsKey(id));
    _reminded.removeWhere((id, _) => !byId.containsKey(id));
    _arrivals.removeWhere((id) => !byId.containsKey(id));
    if (target == null) return;

    // 5. Ochish yoki yangilash.
    final others = list.where((o) => o.id != target.id && candidate(o)).length;
    final content = DeadlineLive.waiting(l, target, count: others);
    final remind = _reminders.remove(target.id);
    final arrived = _arrivals.remove(target.id);
    final alert = remind != null
        ? DeadlineLive.soon(l, target, remind)
        : (arrived ? DeadlineLive.arrived(l, target) : null);
    // Til almashdi: sarlavha qismi yangilanmaydi — orol qayta yaratiladi.
    if (_sent != null && _tracked?.id == target.id && _sentLang != lang) {
      await live.end(LiveKind.deadline, target.id);
      _sent = null;
      _sentLang = null;
    }
    final sent = _sent;
    if (sent != null && _tracked?.id == target.id) {
      _tracked = target;
      if (sent == content && alert == null) return;
      final ok = await live.update(
        LiveKind.deadline,
        target.id,
        content,
        alert: alert,
        staleAt: target.deadlineAt,
        relevance: DeadlineLive.relevance,
      );
      if (ok) {
        _sent = content;
        return;
      }
      // Faqat orol haqiqatan yo'q bo'lsa (foydalanuvchi surib yopgan —
      // `gone`) qayta ochilmaydi; navbatdagisi olinadi. Boshqa xato (kanal,
      // fonda): oxirgi yuborilgan holat saqlanadi — keyingi tekshiruvda yana
      // yangilanadi (orol eskirgan "Javob kutilmoqda" bilan yetim qolmasin).
      if (live.errorOf(LiveKind.deadline, target.id) != LiveError.gone) return;
      _finish(target.id, target.deadlineAt);
      _tracked = null;
      _sent = null;
      _sentLang = null;
      _schedule();
      return;
    }
    _tracked = target;
    final ok = await live.show(
      DeadlineLive.headerOf(l, target),
      content,
      alert: alert,
      staleAt: target.deadlineAt,
      relevance: DeadlineLive.relevance,
    );
    // Ochilmadi (masalan, ilova fonda yoki Live Activity o'chirilgan) —
    // ilova old fonga qaytganda ([_onResume]) yoki keyingi tekshiruvda yana.
    _sent = ok ? content : null;
    _sentLang = ok ? lang : null;
  }

  /// Javob kutayotganlar, muddati eng yaqini birinchi: navbat (o'qilgan
  /// bo'lsa) yoki kabinet, ustiga ro'yxatda hali yo'q payload buyurtmalari.
  List<DeadlineTarget> _targets(DateTime now) {
    final q = _queue;
    final out = <DeadlineTarget>[];
    final queueReady = q != null && (q.items.isNotEmpty || (!q.loading && q.error == null));
    if (queueReady) {
      for (final i in q.items) {
        if (i.waiting && i.source != AnswerSource.document && i.id.isNotEmpty) out.add(DeadlineTarget.fromItem(i));
      }
    } else {
      for (final o in _cabinet?.waitingOrders ?? const []) {
        if (o.id.isNotEmpty) out.add(DeadlineTarget.fromCabinet(o));
      }
    }
    final index = {for (final (n, t) in out.indexed) t.id: n};
    final cabinetAt = _cabinetAt;
    _provisional.removeWhere((id, p) {
      final n = index[id];
      if (n != null) {
        // Ro'yxatda paydo bo'ldi: payload'dagi (oyna, nom) bo'sh maydonlarni to'ldiradi.
        out[n] = out[n].mergedWith(p.target);
        return true;
      }
      final stale = cabinetAt != null && cabinetAt.isAfter(p.at) && now.difference(p.at) >= provisionalGrace;
      return stale || !p.target.openAt(now);
    });
    out.addAll(_provisional.values.map((p) => p.target));
    final rows = out.indexed.toList()
      ..sort((a, b) {
        final x = a.$2.deadlineAt;
        final y = b.$2.deadlineAt;
        final c = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : x.compareTo(y));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final (_, t) in rows) t];
  }

  /// Kuzatilgan buyurtma nima bilan yakunlandi: shu ilovadagi javob →
  /// muddat → socket sababi → sotuvchi ro'yxatidagi holat → noma'lum.
  DeadlineEnd _endOf(String id, AnswerOutcome? outcome, DeadlineTarget t, DateTime now) {
    switch (outcome) {
      case AnswerOutcome.accepted:
        return DeadlineEnd.accepted;
      case AnswerOutcome.declined:
        return DeadlineEnd.declined;
      case AnswerOutcome.taken:
        return DeadlineEnd.taken;
      case AnswerOutcome.expired:
        return DeadlineEnd.expired;
      case AnswerOutcome.forbidden:
        return DeadlineEnd.closed;
      case null:
        break;
    }
    // Qaytarib olindi (`assignment_revoked`) — boshqa mutaxassisga o'tdi.
    if (ref.read(answerProvider).isRevoked(id, deadline: t.deadlineAt)) return DeadlineEnd.reassigned;
    if (!t.openAt(now)) return DeadlineEnd.expired;
    return switch (_causes[id]) {
      NewOrderCause.accepted => DeadlineEnd.accepted,
      NewOrderCause.cancelled => DeadlineEnd.cancelled,
      NewOrderCause.expired => DeadlineEnd.expired,
      NewOrderCause.reassigned => DeadlineEnd.reassigned,
      null => _settledEnd(id) ?? DeadlineEnd.closed,
    };
  }

  /// Sotuvchi ro'yxatida (o'qilgan bo'lsa) endi javob kutmayotgan buyurtma
  /// holati: rad etilgan, bekor qilingan yoki qabul qilingan (boshqa joyda).
  DeadlineEnd? _settledEnd(String id) {
    if (!ref.read(sellerOrdersProvider.exists)) return null;
    final o = ref.read(sellerOrdersProvider).value?.items.where((x) => x.id == id).firstOrNull;
    if (o == null || awaitsAnswer(o)) return null;
    final s = o.status.toLowerCase();
    if (s == 'declined' || s == 'rejected') return DeadlineEnd.declined;
    if (SellerOrder.stopped.contains(s)) return DeadlineEnd.cancelled;
    return DeadlineEnd.accepted;
  }

  /// Kuzatilgan Live Activity'ni darhol (yakuniy holatsiz) yopadi.
  Future<void> _close(LiveActivityService live) async {
    final t = _tracked;
    if (t == null) return;
    _tracked = null;
    _sent = null;
    _sentLang = null;
    await live.end(LiveKind.deadline, t.id);
  }

  /// [keep] dan boshqa ochiq `deadline` Live Activity'lari.
  Future<void> _endLeftovers(LiveActivityService live, {String? keep}) async {
    for (final a in await live.active()) {
      if (a.kind == LiveKind.deadline && a.refId != keep) await live.end(LiveKind.deadline, a.refId);
    }
  }

  /// Muddat o'tganda (ilova ochiq bo'lsa yoki qayta ochilganda) qayta
  /// tekshiriladi: "muddati tugadi" bilan yopiladi, navbatdagisi ochiladi.
  /// Payload'dan ochilgani tasdiqlanmasa — [provisionalGrace] dan keyin ham.
  void _arm() {
    _timer?.cancel();
    _timer = null;
    final now = _now();
    DateTime? at = _tracked?.deadlineAt?.add(_slack);
    for (final p in _provisional.values) {
      final check = p.at.add(provisionalGrace + _slack);
      if (at == null || check.isBefore(at)) at = check;
    }
    if (at == null) return;
    final wait = at.difference(now);
    _timer = Timer(wait.isNegative ? Duration.zero : wait, _schedule);
  }

  // ── Yakunlanganlar (Prefs) ─────────────────────────────────────────────

  bool _isFinished(DeadlineTarget t) {
    if (!_finished.containsKey(t.id)) return false;
    final was = _finished[t.id];
    final now = t.deadlineAt;
    // Yangi muddat bilan qayta biriktirilgan — yangi orol.
    if (was == null || now == null) return true;
    return was.difference(now).abs() < AnswerState.sameDeadline;
  }

  void _finish(String id, DateTime? deadline) {
    _finished[id] = deadline;
    _saveFinished();
  }

  void _loadFinished() {
    _finished.clear();
    final prefs = _prefs();
    if (prefs == null || _userId.isEmpty) return;
    final oldest = _now().subtract(keepDone);
    for (final e in prefs.sellerLiveDone(_userId).entries) {
      final deadline = e.value <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(e.value, isUtc: true);
      if (deadline != null && deadline.isBefore(oldest)) continue;
      _finished[e.key] = deadline;
    }
  }

  void _saveFinished() {
    final prefs = _prefs();
    if (prefs == null || _userId.isEmpty) return;
    final oldest = _now().subtract(keepDone);
    _finished.removeWhere((_, d) => d != null && d.isBefore(oldest));
    // Eng ko'pi 50 ta (muddatsizlari ham cheksiz to'planmasin).
    while (_finished.length > 50) {
      _finished.remove(_finished.keys.first);
    }
    final map = {for (final e in _finished.entries) e.key: e.value?.millisecondsSinceEpoch ?? 0};
    unawaited(prefs.setSellerLiveDone(_userId, map).catchError((Object _) {}));
  }

  /// Sozlamalar (testlarda bo'lmasligi mumkin — unda faqat xotirada).
  Prefs? _prefs() {
    try {
      return ref.read(prefsProvider);
    } catch (_) {
      return null;
    }
  }
}
