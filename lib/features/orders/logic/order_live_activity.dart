import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_realtime_event.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_live_content.dart';

/// Mijoz buyurtmasining Live Activity'si (iOS: Dynamic Island va ekran
/// qulfi). Ilovadan chiqilgandan keyin ham sanaydi — halqa va taymerni
/// telefonning o'zi yuritadi: mutaxassis javobi muddati
/// (`acceptance_deadline_at`; o'tsa — "Boshqa mutaxassis tanlanmoqda"),
/// davomini tanlash, ish topshirish muddati (8 soatdan kam qolganda) va
/// baholash oynasi. Holati — orolda ko'rsatilayotgan buyurtma id'si (null —
/// yo'q). Ilova bo'yi tirik (autoDispose emas): `app.dart` uni ushlab turadi
/// va kirish hamda qaytishda [resume] ni chaqiradi.
///
/// - Bir vaqtda BITTA orol — eng muhim buyurtma (tanlov → baholash → javob
///   kutish → ish muddati), qolganlari "+N buyurtma". Sanoqli orol boshqasiga
///   almashtirilmaydi.
/// - Manba — mijoz buyurtmalari (`GET /marketplace/me/orders?role_view=client`,
///   birinchi sahifa); ro'yxatda yo'q kuzatilayotgani — tafsilot. Qayta
///   o'qiladi: [resume] da, buyurtma hodisalarida ([isLiveEvent]: qabul
///   qilindi, qayta biriktirish, ish boshlandi/yakunlandi, tanlov...),
///   socket qayta ulanganda va muddat o'tganda (ilova ishlab turganda).
///   Buyurtma sahifasi [track] bilan darhol beradi.
/// - Yangi orol faqat sanoqli yoki mijoz amali kerak holatda
///   ([OrderLiveView.opens]); "qabul qildi", "ko'rib chiqilmoqda" kabilar —
///   faqat ochiq orolni yangilaydi. Yakunlangani yakuniy holat bilan yopiladi.
/// - Alert faqat holat oldinga siljiganda ([orderLiveAlert]).
/// - Tugmalar ("Chatni ochish", "Baholash") yoki til o'zgarsa orol qayta
///   yaratiladi (sarlavha qismi yangilanmaydi) — faqat ilova ekranda
///   bo'lganda (iOS yangi orolni faqat shunda ochadi); fonda — mavjud orol
///   yangilanadi, qayta yaratish ilova qaytganda.
/// - Foydalanuvchi surib yopgan orol shu bosqichda qayta ochilmaydi.
/// - Live Activity yo'q (Android, eski iOS, sozlamada o'chiq) — so'rov ham
///   yuborilmaydi. Mijoz bo'lmasa hech narsa qilmaydi.
///
/// Chiqishda Live Activity'larni ilova o'zi yopadi (`endAll`); bu yerda
/// foydalanuvchi almashsa faqat kuzatuv to'xtaydi.
final orderLiveActivityProvider = NotifierProvider<OrderLiveActivity, String?>(OrderLiveActivity.new);

class OrderLiveActivity extends Notifier<String?> {
  OrderLiveActivity({DateTime Function()? now, bool Function()? foreground})
    : _now = now ?? _utcNow,
      _foreground = foreground ?? _appVisible;

  static DateTime _utcNow() => DateTime.now().toUtc();

  /// Socket hodisalari shuncha jim turgach ro'yxat qayta o'qiladi.
  static const debounce = Duration(milliseconds: 600);

  /// Ro'yxatni qayta o'qishlar orasi (hodisalar to'lqini bitta so'rov bo'lsin).
  static const minFetchGap = Duration(seconds: 2);

  /// Muddat taymeri biroz kechroq uradi (soat farqi bo'lsa ham muddat o'tgan bo'lsin).
  static const _slack = Duration(milliseconds: 500);

  /// Buyurtma bosqichini o'zgartirishi mumkin bo'lgan hodisalar (joylashuv,
  /// muzokara, nazorat ro'yxati kabilar — yo'q).
  static final _lifecycle = RegExp(
    r'accept|paid|reassign|resolution|assignment|start|complet|cancel|refund|rating|rated|declin|reject|expir|review|complaint|rework',
  );

  final DateTime Function() _now;
  final bool Function() _foreground;

  /// Orolda ko'rsatilayotgan buyurtma.
  String? _tracked;

  /// Unda oxirgi ko'rsatilgan bosqich (alert uchun; null — noma'lum).
  String? _phase;

  /// Uning sarlavha imzosi (til va tugmalar); null — noma'lum (ilova oldin
  /// ochib qoldirgan orol).
  String? _sig;

  /// Ilova oldin ochib qoldirgan, hali ko'rib chiqilmagan orollar ([resume]).
  final _adopted = <String>{};

  /// Oxirgi o'qilgan ro'yxat (birinchi sahifa).
  List<MarketOrder> _rows = const [];

  /// Ro'yxatdan yangiroq ma'lumot: tafsilot yoki [track].
  final _extra = <String, MarketOrder>{};

  /// Backendda endi yo'q (404/403/410) — orol darhol yopiladi.
  final _gone = <String>{};

  /// Foydalanuvchi surib yopgan orollar: id → o'sha paytdagi bosqich (shu
  /// bosqichda qayta ochilmaydi).
  final _dismissed = <String, String>{};

  /// [track] qilingan buyurtma — navbatdagi tekshiruvda ustun.
  String? _prefer;

  /// Holat vaqt o'tishi bilan o'zgaradigan eng yaqin payt.
  DateTime? _nextAt;

  /// Foydalanuvchi almashganda oshadi: eski so'rov javoblari tashlanadi.
  int _epoch = 0;

  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;
  StreamSubscription<bool>? _enablement;
  Timer? _debounce;
  Timer? _timer;
  DateTime? _fetchedAt;
  Future<void> _queue = Future<void>.value();
  bool _queued = false;
  bool _fetchWanted = false;

  LiveActivityService get _live => ref.read(liveActivityProvider);
  AppLocalizations get _l => lookupAppLocalizations(ref.read(localeProvider));
  String get _lang => ref.read(localeProvider).toLanguageTag();

  static String? _clientOf(SessionState s) => s.isSignedIn && s.isClient ? s.user!.id : null;

  String? get _client => _clientOf(ref.read(sessionProvider));

  @override
  String? build() {
    ref.listen(sessionProvider.select(_clientOf), (previous, next) {
      if (previous != next) _reset();
    });
    // Til almashdi: sarlavha qismi yangilanmaydi — orol qayta yaratiladi.
    ref.listen(localeProvider, (previous, next) {
      // Birinchi qiymat (til endi yuklandi) — almashish emas.
      if (previous != null && previous != next && _tracked != null) _schedule();
    }, weak: true);
    ref.onDispose(() {
      _unlisten();
      _timer?.cancel();
    });
    return null;
  }

  /// Buyurtma orolda ko'rsatilmoqda.
  bool isTracked(String orderId) => _tracked == orderId;

  /// `/ws/users/me` hodisasi buyurtma bosqichini o'zgartirishi mumkinmi
  /// (qabul, qayta biriktirish, ish, tanlov, baholash, bekor qilish).
  static bool isLiveEvent(Map<String, dynamic> ev) {
    if (OrderRealtimeEvent.tryParse(ev) == null) return false;
    var name = str(ev['event']);
    if (name == 'notification.created') name = str(dict(dict(ev['notification'])['data'])['event']);
    name = name.toLowerCase();
    return !name.contains('location') && _lifecycle.hasMatch(name);
  }

  /// Buyurtma sahifasi: yangi ma'lumot darhol orolga.
  /// Sanoqli yoki mijoz amali kerak bo'lsa — yangi orol ham (avval surib
  /// yopilgan bo'lsa ham: foydalanuvchi buyurtmani o'zi ochdi).
  Future<void> track(MarketOrder o) async {
    if (o.id.isEmpty || _client == null) return;
    _extra[o.id] = o;
    _gone.remove(o.id);
    _dismissed.remove(o.id);
    _prefer = o.id;
    _listen();
    _schedule();
    await _queue;
  }

  /// Ilova ochilganda (kirgandan keyin ham) va fondan qaytganda: ochiq
  /// orollar olinadi, ro'yxat qayta o'qiladi, orol yangilanadi yoki ochiladi
  /// (ilova ekranda — iOS shunda ochishga ruxsat beradi).
  Future<void> resume() async {
    if (_client == null) return;
    final live = _live;
    final epoch = _epoch;
    if (!await live.supported()) return;
    final open = [
      for (final a in await live.active())
        if (a.kind == LiveKind.order) a.refId,
    ];
    if (!ref.mounted || epoch != _epoch || _client == null) return;
    final t = _tracked;
    if (t != null && !open.contains(t)) {
      // Surib yopilgan yoki tizim tugatgan — shu bosqichda qayta ochilmaydi.
      _dismissed[t] = _phase ?? '';
      _forgetTracked();
    }
    _adopted
      ..clear()
      ..addAll(open.where((id) => id != _tracked));
    _listen();
    await refresh();
  }

  /// Ro'yxatni qayta o'qib, orolni yangilaydi. Bir vaqtda bitta tekshiruv;
  /// davomida chaqirilsa — keyingisiga qo'shiladi.
  Future<void> refresh() {
    _schedule(fetch: true);
    return _queue;
  }

  // ── Navbat ─────────────────────────────────────────────────────────────

  void _schedule({bool fetch = false}) {
    if (fetch) _fetchWanted = true;
    if (_queued) return;
    _queued = true;
    _queue = _queue
        .then((_) {
          _queued = false;
          return _run();
        })
        .catchError((Object e, StackTrace st) => Zone.current.handleUncaughtError(e, st));
  }

  Future<void> _run() async {
    final epoch = _epoch;
    if (!ref.mounted || _client == null) return;
    final live = _live;
    if (!await live.supported()) {
      // Live Activity yo'q yoki o'chirilgan: so'rov ham yuborilmaydi.
      _fetchWanted = false;
      _forgetTracked();
    } else if (ref.mounted && epoch == _epoch) {
      var ok = true;
      if (_fetchWanted) {
        _fetchWanted = false;
        ok = await _fetch(epoch);
      }
      // Tarmoq xatosi: orol tegilmaydi (keyingi hodisa yoki qaytishda yana).
      if (ok && ref.mounted && epoch == _epoch) {
        await _sync(live, epoch);
        if (ref.mounted && epoch == _epoch) _arm();
      }
    }
    if (ref.mounted && epoch == _epoch) state = _tracked;
  }

  /// Ro'yxat (va unda yo'q kuzatilayotganlar tafsiloti). false — ro'yxat
  /// o'qilmadi.
  Future<bool> _fetch(int epoch) async {
    final repo = ref.read(ordersRepositoryProvider);
    _fetchedAt = DateTime.now();
    final List<MarketOrder> rows;
    try {
      rows = (await repo.list(offset: 0)).items;
    } catch (_) {
      return false;
    }
    if (!ref.mounted || epoch != _epoch) return false;
    _rows = rows;
    final listed = {for (final o in rows) o.id};
    _extra.removeWhere((id, _) => listed.contains(id));
    final missing = {?_tracked, ..._adopted}.where((id) => !listed.contains(id)).toList();
    for (final id in missing) {
      try {
        final o = await repo.detail(id);
        if (o == null) {
          _gone.add(id);
        } else {
          _extra[id] = o;
        }
      } on ApiError catch (e) {
        if (e.isNotFound || e.isForbidden || e.status == 410) _gone.add(id);
      } catch (_) {
        // Keyingi tekshiruvda yana.
      }
      if (!ref.mounted || epoch != _epoch) return false;
    }
    return true;
  }

  Future<void> _sync(LiveActivityService live, int epoch) async {
    bool lost() => !ref.mounted || epoch != _epoch;
    final l = _l;
    final lang = _lang;
    final now = _now();
    final orders = <String, MarketOrder>{for (final o in _rows) o.id: o, ..._extra};
    final views = <String, OrderLiveView>{};
    for (final o in orders.values) {
      final v = orderLiveView(l, o, now: now);
      if (v != null) views[o.id] = v;
    }
    _nextAt = _earliest(views.values.map((v) => v.changesAt), now);

    // 1. Backendda endi yo'qlari — darhol yopiladi.
    for (final id in [..._gone]) {
      _gone.remove(id);
      _adopted.remove(id);
      if (id == _tracked) _forgetTracked();
      await live.end(LiveKind.order, id);
      if (lost()) return;
    }

    // 2. Ilova oldin ochib qoldirganlari: eng muhimi kuzatiladi, qolgani yopiladi.
    if (_adopted.isNotEmpty) {
      if (_tracked == null) {
        final keep = [
          for (final id in _adopted)
            if (views[id] case final v? when !v.finished) v,
        ]..sort(_byImportance);
        if (keep.isNotEmpty) _take(keep.first.orderId, null, null);
      }
      for (final id in [..._adopted]) {
        // Ma'lumot hali yo'q (tarmoq) — keyingi safar.
        if (!orders.containsKey(id)) continue;
        _adopted.remove(id);
        final v = views[id];
        if (v != null && v.finished) {
          await live.end(LiveKind.order, id, last: v.content, dismissAfter: v.dismissAfter);
        } else {
          await live.end(LiveKind.order, id);
        }
        if (lost()) return;
      }
    }

    // 3. Kuzatilayotgani yakunlandi yoki endi orol kerak emas (so'rov bosqichi).
    final t = _tracked;
    if (t != null && orders.containsKey(t)) {
      final v = views[t];
      if (v == null) {
        _forgetTracked();
        await live.end(LiveKind.order, t);
      } else if (v.finished) {
        await _finish(live, t, v);
      }
      if (lost()) return;
    }

    // 4. Qaysi buyurtma orolda: ochig'i (sanoqli bo'lsa — boshqa buyurtma
    // sahifasi ochilsa ham almashtirilmaydi), bo'lmasa eng muhim nomzod;
    // sahifasi ochilgani ([track]) — nomzodlar ichida ustun.
    final candidates = [
      for (final v in views.values)
        if (v.opens && _dismissed[v.orderId] != v.content.phase) v,
    ]..sort(_byImportance);
    final prefer = _prefer;
    _prefer = null;
    final preferred = prefer == null ? null : views[prefer];
    final best = preferred != null && preferred.opens ? preferred : candidates.firstOrNull;
    var head = _tracked;
    if (head == null) {
      head = best?.orderId;
    } else if (best != null && best.orderId != head) {
      final current = views[head];
      final weak = current != null && !current.opens;
      // Almashtirish — eski orol yopilib yangisi ochiladi: faqat ilova ekranda.
      if (weak && _foreground()) head = best.orderId;
    }
    if (head == null) return;
    final v = views[head];
    // Kuzatilayotgani haqida ma'lumot yo'q (tarmoq) — tegilmaydi.
    if (v == null) return;

    // 5. Ochish, yangilash yoki qayta yaratish.
    final others = views.values.where((x) => x.opens && x.orderId != head).length;
    final content = orderLiveWithCount(l, v.content, others);
    final header = orderLiveHeader(l, head, actions: v.actions);
    final sig = _sigOf(lang, v.actions);
    if (head != _tracked) {
      final old = _tracked;
      if (old != null) {
        _forgetTracked();
        await live.end(LiveKind.order, old);
        if (lost()) return;
      }
      final ok = await live.show(header, content, staleAt: v.staleAt, relevance: OrderLive.relevance);
      if (lost()) return;
      // Ochilmadi (ilova fonda, tizim chegarasi) — keyingi tekshiruvda (qaytishda) yana.
      if (ok) _take(head, content.phase, sig);
      return;
    }
    final alert = orderLiveAlert(_phase, content);
    final known = _sig;
    // Sarlavha eskirgan (til yoki tugmalar o'zgardi). Ilova oldin ochib
    // qoldirgan orolniki noma'lum — tugma kerak bo'lsagina qayta yaratiladi.
    final outdated = known == null ? v.actions.isNotEmpty : known != sig;
    final recreate = outdated && _foreground();
    final bool ok;
    if (recreate) {
      // Foydalanuvchi surib yopgan orol qayta tiklanmaydi (sahifasidan
      // [track] qilingani — tiklanadi).
      if (head != prefer && !await _isOpen(live, head)) {
        if (lost()) return;
        _dismissed[head] = _phase ?? content.phase;
        _forgetTracked();
        _schedule();
        return;
      }
      if (lost()) return;
      await live.end(LiveKind.order, head);
      if (lost()) return;
      ok = await live.show(header, content, alert: alert, staleAt: v.staleAt, relevance: OrderLive.relevance);
    } else {
      ok = await live.update(
        LiveKind.order,
        head,
        content,
        alert: alert,
        staleAt: v.staleAt,
        relevance: OrderLive.relevance,
      );
    }
    if (lost()) return;
    if (ok) {
      _phase = content.phase;
      // Fonda yangilangan eskirgan sarlavha — ilova qaytganda qayta yaratiladi.
      if (recreate || !outdated) _sig = sig;
      return;
    }
    if (recreate) {
      // Qayta ochilmadi — keyingi tekshiruvda yangisi ochiladi.
      _forgetTracked();
      return;
    }
    if (live.errorOf(LiveKind.order, head) == LiveError.gone) {
      // Foydalanuvchi surib yopgan: shu bosqichda qayta ochilmaydi, navbatdagisi olinadi.
      _dismissed[head] = _phase ?? content.phase;
      _forgetTracked();
      _schedule();
    }
  }

  /// Yakuniy holat bilan yopadi. Oldinga siljigan bo'lsa (ish yakunlandi) —
  /// avval alert bilan yangilanadi.
  Future<void> _finish(LiveActivityService live, String id, OrderLiveView v) async {
    final alert = orderLiveAlert(_phase, v.content);
    _forgetTracked();
    if (alert != null) {
      await live.update(LiveKind.order, id, v.content, alert: alert, relevance: OrderLive.relevance);
    }
    await live.end(LiveKind.order, id, last: v.content, dismissAfter: v.dismissAfter);
  }

  /// Buyurtma oroli hali ochiqmi (surib yopilmagan, tizim tugatmagan).
  static Future<bool> _isOpen(LiveActivityService live, String id) async {
    for (final a in await live.active()) {
      if (a.kind == LiveKind.order && a.refId == id) return true;
    }
    return false;
  }

  void _take(String id, String? phase, String? sig) {
    _tracked = id;
    _phase = phase;
    _sig = sig;
    _adopted.remove(id);
  }

  void _forgetTracked() {
    _tracked = null;
    _phase = null;
    _sig = null;
  }

  /// Muhimroq oldin: ustunlik, so'ng muddati yaqinrog'i.
  static int _byImportance(OrderLiveView a, OrderLiveView b) {
    final p = a.priority.compareTo(b.priority);
    if (p != 0) return p;
    final x = a.content.endsAt;
    final y = b.content.endsAt;
    if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
    return x.compareTo(y);
  }

  static String _sigOf(String lang, List<LiveAction> actions) =>
      '$lang|${actions.map((a) => '${a.label}>${a.route}').join(',')}';

  static DateTime? _earliest(Iterable<DateTime?> times, DateTime now) {
    DateTime? out;
    for (final t in times) {
      if (t == null || !t.isAfter(now)) continue;
      if (out == null || t.isBefore(out)) out = t;
    }
    return out;
  }

  /// Muddat o'tganda (ilova ishlab turgan bo'lsa) qayta tekshiriladi:
  /// "Boshqa mutaxassis tanlanmoqda", baholash oynasi yopildi, ish sanog'i boshlandi.
  void _arm() {
    _timer?.cancel();
    _timer = null;
    final at = _nextAt;
    if (at == null) return;
    final wait = at.add(_slack).difference(_now());
    _timer = Timer(wait.isNegative ? Duration.zero : wait, () => _schedule(fetch: true));
  }

  // ── Socket ─────────────────────────────────────────────────────────────

  void _listen() {
    if (_events != null) return;
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((e) {
      if (isLiveEvent(e)) _fetchSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _fetchSoon());
    _enablement = _live.enablementChanges.listen((on) {
      if (on) {
        _schedule(fetch: true);
      } else {
        // Tizim hammasini yopdi.
        _forgetTracked();
      }
    });
  }

  void _unlisten() {
    _debounce?.cancel();
    _debounce = null;
    _events?.cancel();
    _reconnects?.cancel();
    _enablement?.cancel();
    _events = null;
    _reconnects = null;
    _enablement = null;
  }

  /// Ro'yxatni qayta o'qish: [debounce] dan keyin, oldingisidan kamida [minFetchGap].
  void _fetchSoon() {
    _debounce?.cancel();
    var wait = debounce;
    final last = _fetchedAt;
    if (last != null) {
      final gap = minFetchGap - DateTime.now().difference(last);
      if (gap > wait) wait = gap;
    }
    _debounce = Timer(wait, () => _schedule(fetch: true));
  }

  /// Boshqa foydalanuvchi yoki chiqish: kuzatuv boshidan.
  void _reset() {
    _epoch++;
    _unlisten();
    _timer?.cancel();
    _timer = null;
    _forgetTracked();
    _adopted.clear();
    _rows = const [];
    _extra.clear();
    _gone.clear();
    _dismissed.clear();
    _prefer = null;
    _nextAt = null;
    _fetchWanted = false;
    _fetchedAt = null;
    if (state != null) state = null;
  }
}

/// Ilova ekranda (iOS yangi Live Activity'ni faqat shunda ochadi). Holat hali
/// noma'lum yoki binding yo'q (testlar) — ha.
bool _appVisible() {
  try {
    final s = SchedulerBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  } catch (_) {
    return true;
  }
}
