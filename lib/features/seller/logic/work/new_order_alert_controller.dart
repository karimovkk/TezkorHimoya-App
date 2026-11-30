import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/ringing_call.dart';
import 'package:tezkor_himoya_app/core/launch/launch_hold.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_cue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_signal.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Hozir oyna ochib bo'lmaydi: ilova qulfi, tashqi ochishni ushlab
/// turuvchilar (qulf paneli so'nmoqda) yoki kirish animatsiyasi. Testlarda
/// almashtiriladi (ilova qulfi platformaga bog'liq).
final newOrderHeldProvider = Provider<bool>(
  (ref) =>
      ref.watch(appLockProvider.select((s) => s.blocksContent)) ||
      ref.watch(launchHoldProvider.select((h) => h.isNotEmpty)) ||
      !ref.watch(introDoneProvider),
);

/// Advokatga yangi buyurtma kelganda — ovoz/tebranish va «Qabul qilish /
/// Rad etish» oynasi (egasi tanlovi «3», 2026-11-21). Holatni
/// `NewOrderAlertHost` chizadi; javob muddati oroli — `DeadlineLiveTracker`
/// (u bu kontrollerni tirik ham ushlaydi).
///
/// - Faqat kirgan, kabineti yuklangan, cheklanmagan va buyurtmaga javob bera
///   oladigan (`accept_orders`) advokat/yurist uchun; boshqalarga hech narsa.
/// - Manbalar: `marketplace.assignment_received` (va bildirishnoma ichidagi
///   `marketplace_assignment_received`) — payload'dan darhol;
///   `assignment_deadline_soon` — "Javob uchun N daqiqa qoldi" (yopilgan
///   oyna ham qayta ochiladi); navbatda ([answerQueueProvider]) yangi paydo
///   bo'lgan javob kutayotgan buyurtma (takliflar, qayta biriktirish, qayta
///   ulanishdan keyin) — faqat marketplace hodisasi yoki qayta ulanishdan
///   keyingi [armedFor] ichida (sahifalash yoki xatodan tiklanish "yangi
///   buyurtma" emas); ilova ochilgandagi birinchi ro'yxat — ogohlantirishsiz
///   (bosh sahifadagi karta ko'rsatadi). Tezkor so'rov va hujjat so'rovi —
///   engil xabar ([NewWorkNotice], rol siyosati ochsa).
/// - Takrorsiz (web `MarketWatcher`): bir xil hodisa [duplicateWindow] ichida
///   — tashlanadi, [repeatWindow] ichida — yangi ogohlantirish emas; yopilgan
///   yoki javob berilgan buyurtma (o'sha muddatga) qayta chiqmaydi.
/// - Ko'rsatilmaydi: ilova qulfi va kirish animatsiyasida — ochilgach;
///   kiruvchi qo'ng'iroq jiringlayotganda ([ringingCallIdProvider]: banner,
///   to'liq ekran yoki qulf ustida) — jiringlash tugaguncha (ohang ustiga
///   ohang chalinmaydi, banner qo'ng'iroq banneri ostida qolmaydi): rad
///   etilsa yoki javobsiz qolsa — oyna va signal, qabul qilinsa — ovozsiz banner;
///   faol qo'ng'iroqda — oyna o'rniga ovozsiz banner ([NewOrderView.banner]);
///   o'sha buyurtma sahifasi ochiq bo'lsa — host [skip] qiladi.
/// - Ovoz va tebranish ([newOrderCueProvider]) — oyna haqiqatan ko'rsatilganda
///   ([shown]), ketma-ket kelganlarda [cueGap] dan tez emas.
/// - Buyurtma qaytarib olindi (2026-11-21, `marketplace.assignment_revoked`;
///   belgi — [AnswerState.isRevoked]): ko'rsatilayotgan oynada — "Buyurtma
///   boshqa mutaxassisga o'tdi" ([NewOrderAlertState.revoked]), javob
///   tugmalarisiz, [newOrderRevokedFor] dan keyin o'zi yopiladi; navbatda
///   turgani yoki qo'ng'iroq paytidagi banneri — darhol olib tashlanadi. O'sha
///   buyurtma yana biriktirilsa (`assignment_received`) — belgi olinadi.
final newOrderAlertProvider = NotifierProvider<NewOrderAlertController, NewOrderAlertState>(
  NewOrderAlertController.new,
);

typedef _Gate = ({bool active, String uid, bool urgent, bool docs});

_Gate _gateOf(SessionState s) {
  final active = s.isSignedIn && s.isSeller && s.seller != null && canAnswerAssignments(s);
  final sections = active ? visibleWorkSections(s) : const <WorkSection>[];
  return (
    active: active,
    uid: s.user?.id ?? '',
    urgent: sections.contains(WorkSection.urgent),
    docs: sections.contains(WorkSection.documents),
  );
}

class NewOrderAlertController extends Notifier<NewOrderAlertState> {
  NewOrderAlertController({DateTime Function()? now}) : _now = now ?? _utcNow;

  static DateTime _utcNow() => DateTime.now().toUtc();

  final DateTime Function() _now;

  /// Bir hodisaning takrori (socket va bildirishnoma birga keladi) — tashlanadi.
  static const duplicateWindow = Duration(milliseconds: 1500);

  /// Shu buyurtma uchun shuncha vaqt ichida yangi ogohlantirish yo'q (web 20 s).
  static const repeatWindow = Duration(seconds: 20);

  /// Marketplace hodisasi yoki qayta ulanishdan keyin navbatda paydo bo'lgan
  /// buyurtma shuncha vaqt "yangi" hisoblanadi.
  static const armedFor = Duration(seconds: 15);

  /// Ketma-ket ovozlar orasi (bir nechta buyurtma birga kelsa — bitta signal).
  static const cueGap = Duration(seconds: 10);

  /// Engil xabar shuncha turadi.
  static const noticeFor = Duration(seconds: 8);

  _Gate? _gate;

  /// Navbatdagi ogohlantirishlar (kelish tartibida); ko'rsatilayotgani ham shu yerda.
  final _alerts = <String, NewOrderAlert>{};

  /// Yopilgan yoki o'tkazib yuborilganlar: id → o'sha paytdagi muddat.
  final _handled = <String, DateTime?>{};

  /// Takrorlarni tashlash: hodisa kaliti → oxirgi vaqt.
  final _last = <String, DateTime>{};

  /// Ovozi chalingan ogohlantirishlar (har biri bir marta).
  final _cued = <String>{};

  /// Navbatdan chiqib ketgan (boshqa joyda hal bo'lgan) ko'rsatilayotgani.
  final _gone = <String>{};

  /// [_gone] sabablari (ma'lum bo'lsa).
  final _goneCause = <String, NewOrderCause>{};

  /// Qaytarib olingan va sababi ko'rsatilayotgan oyna — zaxira yopish taymeri
  /// (oyna o'zi [newOrderRevokedFor] dan keyin yopiladi).
  Timer? _revokeTimer;

  /// Oldingi navbatdagi id'lar (null — ilova ochilgandagi birinchi ro'yxat hali kelmagan).
  Set<String>? _known;
  AnswerQueue? _queue;
  DateTime? _armedUntil;
  DateTime? _lastCue;

  /// Host hozir ko'rsatayotgan ogohlantirish.
  String? _shown;

  /// Qo'ng'iroq paytida banner bosildi — shu buyurtma oynada ochiladi.
  String? _forceSheet;
  NewWorkNotice? _notice;
  Timer? _noticeTimer;

  bool _held = false;

  /// Kiruvchi qo'ng'iroq jiringlayapti ([ringingCallIdProvider]) — yangi
  /// ogohlantirish va engil xabar kutadi, ovoz chalinmaydi.
  bool _ringing = false;

  /// Hozir yangi ogohlantirish ko'rsatilmaydi (qulf, kirish yoki jiringlash).
  bool get _waiting => _held || _ringing;

  /// [newOrderCallBusyProvider] (B bosqichida — faol qo'ng'iroq).
  bool _callBusy = false;

  /// Host ko'rdi: ildiz navigatori tepasida qo'ng'iroq sahifasi ([setCallScreen]).
  bool _callScreen = false;
  bool _building = false;

  bool get _busy => _callBusy || _callScreen;

  @override
  NewOrderAlertState build() {
    _building = true;
    try {
      final gate = ref.watch(sessionProvider.select(_gateOf));
      if (_gate?.uid != gate.uid || !gate.active) _reset();
      _gate = gate;
      if (!gate.active) return NewOrderAlertState.idle;
      ref.onDispose(() {
        _noticeTimer?.cancel();
        _noticeTimer = null;
        _revokeTimer?.cancel();
        _revokeTimer = null;
      });
      ref.listen(newOrderHeldProvider, (_, held) {
        _held = held;
        _emit();
      }, fireImmediately: true);
      ref.listen(ringingCallIdProvider.select((id) => id != null), (_, ringing) {
        _ringing = ringing;
        _emit();
      }, fireImmediately: true);
      ref.listen(newOrderCallBusyProvider, (_, busy) {
        _callBusy = busy;
        if (!_busy) _forceSheet = null;
        _emit();
      }, fireImmediately: true);
      // Shu ilovada (boshqa kartadan) javob berilgan buyurtma navbatdan chiqadi.
      ref.listen(answerProvider, (_, _) => _emit());
      ref.listen(answerQueueProvider(AnswerQueueScope.home), (_, q) => _onQueue(q), fireImmediately: true);
      final socket = ref.read(userSocketProvider);
      final events = socket.events.listen(_onEvent);
      final reconnects = socket.reconnected.listen((_) => _arm(_now()));
      ref.onDispose(() {
        events.cancel();
        reconnects.cancel();
      });
      // Qayta qurilishda bekor qilingan xabar taymeri — qolgan vaqtga.
      if (_notice != null) _armNotice();
      return _compose();
    } finally {
      _building = false;
    }
  }

  // ── Host uchun ─────────────────────────────────────────────────────────

  /// Host ogohlantirishni ko'rsatdi (oyna yoki banner). Ovoz va tebranish —
  /// har ogohlantirishga bir marta; qo'ng'iroq paytida — yo'q (banner bosilib
  /// oyna ochilganda ham); qo'ng'iroq tugab oyna chiqqanda — chalinadi.
  void shown(String id) {
    final a = _alerts[id];
    if (a == null) return;
    _shown = id;
    if (!_busy && !_ringing) _cue(_cueKindOf(a), _cueKey(a));
    _emit();
  }

  /// Oyna yopildi: javob berildi, "Keyinroq", sahifa ochildi yoki surib
  /// yopildi. Shu muddatga qayta chiqmaydi (eslatmadan tashqari).
  void closed(String id) {
    final a = _alerts.remove(id);
    if (a != null) _handled[id] = a.item.deadlineAt;
    _gone.remove(id);
    _goneCause.remove(id);
    if (_shown == id) _shown = null;
    if (_forceSheet == id) _forceSheet = null;
    _emit();
  }

  /// Ko'rsatib bo'lmaydi — o'sha buyurtma sahifasi ochiq (u o'zi javob
  /// panelini ko'rsatadi; web `holdMarketOrder`). Ovozsiz yopiladi.
  void skip(String id) => closed(id);

  /// Host: ildiz navigatori tepasida qo'ng'iroq (yoki kiruvchi qo'ng'iroq)
  /// sahifasi bor-yo'qligi. Qo'ng'iroq ekrani GoRouter yo'li emas (oddiy
  /// sahifa), shuning uchun buni host ko'radi: bor bo'lsa oyna o'rniga
  /// ovozsiz banner ([newOrderCallBusyProvider] ulanmagan bo'lsa ham).
  void setCallScreen(bool on) {
    if (_callScreen == on) return;
    _callScreen = on;
    if (!_busy) _forceSheet = null;
    _emit();
  }

  /// Qo'ng'iroq paytidagi banner bosildi — oyna ochilsin.
  void expand(String id) {
    if (!_alerts.containsKey(id)) return;
    _forceSheet = id;
    _emit();
  }

  /// Engil xabar yopildi yoki bosildi.
  void clearNotice() {
    _noticeTimer?.cancel();
    _noticeTimer = null;
    if (_notice == null) return;
    _notice = null;
    _emit();
  }

  // ── Manbalar ───────────────────────────────────────────────────────────

  void _onEvent(Map<String, dynamic> ev) {
    final sig = NewOrderSignal.of(ev);
    if (sig == null || !ref.mounted) return;
    final now = _now();
    switch (sig.event) {
      case NewOrderEvent.assigned:
        _arm(now);
        // Qaytarib olingan buyurtma yana shu advokatga biriktirildi.
        if (sig.orderId.isNotEmpty) ref.read(answerProvider.notifier).clearRevoke(sig.orderId);
        if (sig.orderId.isNotEmpty) _offer(_itemOf(sig, now), NewOrderReason.arrived, now, provisional: true);
      case NewOrderEvent.reminder:
        if (sig.orderId.isNotEmpty) {
          _offer(_itemOf(sig, now), NewOrderReason.reminder, now, minutesLeft: sig.minutesLeft, provisional: true);
        }
      case NewOrderEvent.reassigned || NewOrderEvent.settled || NewOrderEvent.refresh:
        _arm(now);
        if (sig.revoked && sig.orderId.isNotEmpty) {
          // Belgi (javob muddati oroli ham qo'yadi — takror chaqiruv o'zgartirmaydi).
          final id = sig.orderId;
          final deadline =
              _alerts[id]?.item.deadlineAt ?? _queue?.items.where((i) => i.id == id).firstOrNull?.deadlineAt;
          ref.read(answerProvider.notifier).revoke(id, at: sig.revokedAt, deadline: deadline);
          _dropRevoked(id);
          _emit();
        }
      case NewOrderEvent.urgent:
        if (_gate?.urgent ?? false) _noticeOf(NewWorkKind.urgent, sig, now);
      case NewOrderEvent.document:
        if (_gate?.docs ?? false) _noticeOf(NewWorkKind.document, sig, now);
    }
  }

  void _arm(DateTime now) => _armedUntil = now.add(armedFor);

  /// Navbat yangilandi: yangi paydo bo'lganlar (hodisadan keyin) —
  /// ogohlantirish; ogohlantirishlar ma'lumoti — to'liqrog'i bilan;
  /// navbatdan chiqib ketgani — "boshqa joyda hal bo'ldi".
  void _onQueue(AnswerQueue q) {
    _queue = q;
    if (q.loading) {
      _emit();
      return;
    }
    final now = _now();
    final all = {for (final i in q.items) i.id: i};
    final known = _known;
    if (known != null && _armedUntil != null && now.isBefore(_armedUntil!)) {
      for (final i in q.pending) {
        if (!known.contains(i.id)) _offer(i, NewOrderReason.arrived, now, emit: false);
      }
    }
    _known = all.keys.toSet();
    final answers = ref.read(answerProvider);
    for (final id in _alerts.keys.toList()) {
      final a = _alerts[id]!;
      final fresh = all[id];
      if (answers.isRevoked(id, deadline: a.item.deadlineAt)) {
        _dropRevoked(id);
      } else if (fresh != null) {
        _alerts[id] = a.copyWith(item: fresh, confirmed: true);
        _gone.remove(id);
        _goneCause.remove(id);
      } else if (a.confirmed && answers.outcomeOf(id, deadline: a.item.deadlineAt) == null) {
        // Navbatda bor edi, endi yo'q va shu ilovada javob berilmagan.
        if (_shown == id) {
          _gone.add(id);
        } else {
          _alerts.remove(id);
        }
      }
    }
    _emit();
  }

  /// Buyurtma qaytarib olindi: ko'rsatilayotgan oynada — sababi bilan
  /// ([NewOrderAlertState.revoked]; [newOrderRevokedFor] dan keyin yopiladi);
  /// qo'ng'iroq paytidagi bannerda yoki navbatda — darhol olib tashlanadi
  /// (o'sha muddatga qayta chiqmaydi).
  void _dropRevoked(String id) {
    final a = _alerts[id];
    if (a == null) return;
    final sheet = _shown == id && !(_busy && _forceSheet != id);
    if (sheet) {
      if (_goneCause[id] == NewOrderCause.reassigned) return;
      _gone.add(id);
      _goneCause[id] = NewOrderCause.reassigned;
      _revokeTimer?.cancel();
      // Zaxira: oyna o'zi yopilmasa (host ko'rsata olmagan) — biroz keyin.
      _revokeTimer = Timer(newOrderRevokedFor + const Duration(seconds: 2), () {
        _revokeTimer = null;
        if (ref.mounted && _goneCause[id] == NewOrderCause.reassigned && _alerts.containsKey(id)) closed(id);
      });
      return;
    }
    _alerts.remove(id);
    _handled[id] = a.item.deadlineAt;
    _gone.remove(id);
    _goneCause.remove(id);
    if (_shown == id) _shown = null;
    if (_forceSheet == id) _forceSheet = null;
  }

  /// Payload'dan yozuv: navbatda bo'lsa — o'sha (to'liqrog'i), bo'lmasa
  /// payload ma'lumoti (xizmat nomi, muddat, ish raqami).
  AnswerItem _itemOf(NewOrderSignal sig, DateTime now) {
    final known = _queue?.items.where((i) => i.id == sig.orderId).firstOrNull;
    if (known != null) return known;
    final minutes = sig.minutesLeft;
    final deadline = sig.deadlineAt ?? (minutes == null ? null : now.add(Duration(minutes: minutes)));
    return AnswerItem(
      id: sig.orderId,
      source: AnswerSource.assignment,
      title: sig.serviceTitle,
      deadlineAt: deadline,
      cabinet: CabinetOrder(
        id: sig.orderId,
        title: '',
        serviceName: sig.serviceTitle,
        status: '',
        region: '',
        createdAt: null,
        deadlineAt: deadline,
        source: 'marketplace',
        workId: sig.workId,
        responseMinutes: sig.responseMinutes,
      ),
    );
  }

  void _offer(
    AnswerItem item,
    NewOrderReason reason,
    DateTime now, {
    int? minutesLeft,
    bool provisional = false,
    bool emit = true,
  }) {
    final id = item.id;
    if (id.isEmpty || item.source == AnswerSource.document || item.overdueAt(now)) return;
    // Shu ilovada javob berilgan yoki qaytarib olingan (o'sha muddatga) — kerak emas.
    final answers = ref.read(answerProvider);
    if (answers.outcomeOf(id, deadline: item.deadlineAt) != null) return;
    if (answers.isRevoked(id, deadline: item.deadlineAt)) return;
    final key = reason == NewOrderReason.reminder ? 'soon:$id:${minutesLeft ?? 0}' : 'new:$id';
    final last = _last[key];
    _last[key] = now;
    if (last != null && now.difference(last) < duplicateWindow) return;
    final prev = _alerts[id];
    if (prev != null) {
      // Allaqachon navbatda — eslatma sababini yangilaydi (ko'rsatilayotgan
      // bo'lsa — eslatma signali).
      if (reason == NewOrderReason.reminder && (last == null || now.difference(last) >= repeatWindow)) {
        final next = prev.copyWith(reason: reason, minutesLeft: minutesLeft);
        _alerts[id] = next;
        if (_shown == id && !_busy && !_ringing) _cue(NewOrderCueKind.reminder, _cueKey(next));
      }
      if (emit) _emit();
      return;
    }
    if (last != null && now.difference(last) < repeatWindow) return;
    // Yopilgan / o'tkazib yuborilgan (o'sha muddatga) — yangi kelish emas;
    // eslatma esa yana ko'rsatiladi.
    if (reason == NewOrderReason.arrived && _handledFor(id, item.deadlineAt)) return;
    _alerts[id] = NewOrderAlert(item: item, reason: reason, at: now, minutesLeft: minutesLeft, confirmed: !provisional);
    if (emit) _emit();
  }

  bool _handledFor(String id, DateTime? deadline) {
    if (!_handled.containsKey(id)) return false;
    final was = _handled[id];
    if (was == null || deadline == null) return true;
    return was.difference(deadline).abs() < AnswerState.sameDeadline;
  }

  void _noticeOf(NewWorkKind kind, NewOrderSignal sig, DateTime now) {
    final key = 'notice:${kind.name}:${sig.recordId}';
    final last = _last[key];
    _last[key] = now;
    if (last != null && now.difference(last) < repeatWindow) return;
    _notice = NewWorkNotice(kind: kind, at: now, recordId: sig.recordId);
    _armNotice();
    if (!_busy && !_waiting) _cue(NewOrderCueKind.notice, '$key@${now.microsecondsSinceEpoch}');
    _emit();
  }

  /// Engil xabar [noticeFor] dan keyin o'zi yopiladi (qolgan vaqtga).
  void _armNotice() {
    final n = _notice;
    _noticeTimer?.cancel();
    _noticeTimer = null;
    if (n == null) return;
    final left = noticeFor - _now().difference(n.at);
    _noticeTimer = Timer(left.isNegative ? Duration.zero : left, clearNotice);
  }

  // ── Holat ──────────────────────────────────────────────────────────────

  void _emit() {
    if (_building || !ref.mounted) return;
    final next = _compose();
    if (next != state) state = next;
  }

  NewOrderAlertState _compose() {
    final gate = _gate;
    if (gate == null || !gate.active) return NewOrderAlertState.idle;
    final now = _now();
    final answers = ref.read(answerProvider);
    // Qaytarib olinganlar (belgini javob muddati oroli qo'ygan bo'lishi mumkin).
    for (final id in [
      for (final e in _alerts.entries)
        if (answers.isRevoked(e.key, deadline: e.value.item.deadlineAt)) e.key,
    ]) {
      _dropRevoked(id);
    }
    // Javob berilgan yoki muddati o'tgan (ko'rsatilmayotgan) ogohlantirishlar tashlanadi.
    _alerts.removeWhere(
      (id, a) => id != _shown && (a.item.overdueAt(now) || answers.outcomeOf(id, deadline: a.item.deadlineAt) != null),
    );
    var current = _shown == null ? null : _alerts[_shown];
    if (current == null) {
      _shown = null;
      if (!_waiting) current = _next();
    }
    final id = current?.id;
    return NewOrderAlertState(
      current: current,
      view: _busy && _forceSheet != id ? NewOrderView.banner : NewOrderView.sheet,
      others: _othersCount(id, now),
      gone: id != null && _gone.contains(id),
      goneCause: id != null && _gone.contains(id) ? _goneCause[id] : null,
      notice: _waiting ? null : _notice,
    );
  }

  /// Navbatdagisi: muddati eng yaqini (muddatsizlari oxirida), teng bo'lsa — kelish tartibi.
  NewOrderAlert? _next() {
    if (_alerts.isEmpty) return null;
    final list = _alerts.values.indexed.toList()
      ..sort((a, b) {
        final x = a.$2.item.deadlineAt;
        final y = b.$2.item.deadlineAt;
        final c = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : x.compareTo(y));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return list.first.$2;
  }

  /// Yana nechta buyurtma javob kutmoqda (navbatdagilar va hali navbatga
  /// tushmagan ogohlantirishlar, [id] dan tashqari).
  int _othersCount(String? id, DateTime now) {
    final ids = <String>{
      for (final i in _queue?.pending ?? const <AnswerItem>[]) i.id,
      for (final a in _alerts.values)
        if (!a.item.overdueAt(now)) a.id,
    }..remove(id);
    return ids.length;
  }

  NewOrderCueKind _cueKindOf(NewOrderAlert a) =>
      a.reason == NewOrderReason.reminder ? NewOrderCueKind.reminder : NewOrderCueKind.arrived;

  String _cueKey(NewOrderAlert a) => a.reason == NewOrderReason.reminder
      ? 'soon:${a.id}:${a.minutesLeft ?? 0}'
      : 'new:${a.id}:${a.at.microsecondsSinceEpoch}';

  void _cue(NewOrderCueKind kind, String key) {
    if (!_cued.add(key)) return;
    final now = _now();
    final last = _lastCue;
    if (last != null && now.difference(last) < cueGap) return;
    _lastCue = now;
    unawaited(ref.read(newOrderCueProvider).play(kind).catchError((Object _) {}));
  }

  void _reset() {
    _alerts.clear();
    _handled.clear();
    _last.clear();
    _cued.clear();
    _gone.clear();
    _goneCause.clear();
    _revokeTimer?.cancel();
    _revokeTimer = null;
    _known = null;
    _queue = null;
    _armedUntil = null;
    _lastCue = null;
    _shown = null;
    _forceSheet = null;
    _callScreen = false;
    _notice = null;
    _noticeTimer?.cancel();
    _noticeTimer = null;
  }
}
