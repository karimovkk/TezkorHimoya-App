import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_live_activity.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';

/// Qo'ng'iroq modullarining soati (testlarda soxta vaqt — `fakeAsync`).
final callRoomNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Vaqti cheklangan uchrashuvning qolgan vaqti (web `CallRoom.tsx`:
/// `remaining`, `callLimitsOf`).
///
/// Hujjat uchrashuvi 15, Tezkor va yordam 30, uchrashuv 60 daqiqa: backend
/// vaqt tugaganda qo'ng'iroqni o'zi yopadi. Qolgan vaqt serverning
/// `remaining_seconds` qiymatidan, uni o'qigan paytdagi telefon soatiga
/// nisbatan olinadi ([endsAt]) — telefon va server soatlari farq qilsa ham
/// sanoq to'g'ri. `remaining_seconds` kelmasa — `auto_end_at`.
///
/// Pauzada vaqt muzlaydi: `paused_remaining_seconds` ([frozenLeft]).
@immutable
class CallClock {
  const CallClock({
    this.timed = false,
    this.endsAt,
    this.paused = false,
    this.frozenLeft = 0,
    this.pausedSince,
    this.pauseUntil,
    this.warnSeq = 0,
  });

  /// Vaqt cheklanmagan (yoki holat hali o'qilmagan).
  static const none = CallClock();

  /// Shuncha soniya qolganda bir marta ogohlantiriladi (matn, ohang, tebranish).
  static const warnAt = 120;

  /// Uzaytirilgandan keyin ogohlantirish qayta yoqiladi: qolgan vaqt
  /// [warnAt] dan shuncha oshgan bo'lsa (15 s lik so'rov sanoqni ±1 s ga
  /// surganda ikki marta aytilmasin).
  static const rearmAbove = warnAt + 30;

  /// Yangi o'qilgan qiymat eskisidan shuncha kam farq qilsa — eski
  /// [endsAt] qoladi (sanoq 1 s ga oldinga-orqaga sakramasin).
  static const stableWithin = Duration(seconds: 2);

  /// Vaqti cheklangan uchrashuv ("Qoldi 12:34").
  final bool timed;

  /// Vaqt tugaydigan payt (telefon soati; pauzada — null).
  final DateTime? endsAt;

  /// Uchrashuv to'xtatilgan: vaqt hisoblanmaydi.
  final bool paused;

  /// Pauzada muzlagan qolgan vaqt, soniya.
  final int frozenLeft;

  /// Pauza boshlanganini bilgan payt (Live Activity'da taymer shu paytda qotadi).
  final DateTime? pausedSince;

  /// Pauza o'zi tugaydigan payt (server `pause_expires_at`).
  final DateTime? pauseUntil;

  /// Ogohlantirishlar hisoblagichi: har ogohlantirishda bittaga o'sadi
  /// (ekran shuni tinglab qisqa xabar ko'rsatadi).
  final int warnSeq;

  /// [now] dagi qolgan soniyalar (0 dan kam emas).
  int secondsLeft(DateTime now) {
    if (!timed) return 0;
    if (paused) return math.max(0, frozenLeft);
    final end = endsAt;
    if (end == null) return 0;
    final ms = end.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  /// Oz qoldi (≤ 2 daqiqa) — sanoq qizil.
  bool lowAt(DateTime now) => timed && !paused && secondsLeft(now) <= warnAt;

  /// [at] paytida vaqt tugagan edi (3 s xato bilan) — "Uchrashuv vaqti tugadi".
  bool expiredAt(DateTime at) {
    final end = endsAt;
    return timed && !paused && end != null && !at.isBefore(end.subtract(const Duration(seconds: 3)));
  }

  /// Yangi holat ([info]) — [prev] dan davom etadi. [info] null (hali
  /// o'qilmagan yoki xona a'zosi emas) — oldingisi qoladi.
  static CallClock derive(CallInfo? info, CallClock prev, DateTime now) {
    if (info == null) return prev;
    final lim = info.limits;
    if (!lim.hasTimer) return CallClock(warnSeq: prev.warnSeq);
    var left = lim.secondsLeft;
    if (left <= 0 && !lim.paused) {
      final at = lim.autoEndAt;
      if (at != null) left = math.max(0, (at.difference(now).inMilliseconds / 1000).ceil());
    }
    left = math.max(0, left);
    if (lim.paused) {
      return CallClock(
        timed: true,
        paused: true,
        frozenLeft: left,
        pausedSince: prev.paused ? (prev.pausedSince ?? now) : now,
        pauseUntil: lim.pauseExpiresAt,
        warnSeq: prev.warnSeq,
      );
    }
    var endsAt = now.add(Duration(seconds: left));
    final old = prev.endsAt;
    if (prev.timed && !prev.paused && old != null && endsAt.difference(old).abs() < stableWithin) endsAt = old;
    return CallClock(timed: true, endsAt: endsAt, warnSeq: prev.warnSeq);
  }

  CallClock withWarning() => CallClock(
    timed: timed,
    endsAt: endsAt,
    paused: paused,
    frozenLeft: frozenLeft,
    pausedSince: pausedSince,
    pauseUntil: pauseUntil,
    warnSeq: warnSeq + 1,
  );

  @override
  bool operator ==(Object other) =>
      other is CallClock &&
      other.timed == timed &&
      other.endsAt == endsAt &&
      other.paused == paused &&
      other.frozenLeft == frozenLeft &&
      other.pausedSince == pausedSince &&
      other.pauseUntil == pauseUntil &&
      other.warnSeq == warnSeq;

  @override
  int get hashCode => Object.hash(timed, endsAt, paused, frozenLeft, pausedSince, pauseUntil, warnSeq);

  @override
  String toString() => timed
      ? (paused ? 'CallClock(paused, $frozenLeft s, warn $warnSeq)' : 'CallClock(ends $endsAt, warn $warnSeq)')
      : 'CallClock.none';
}

/// Qolgan vaqt. Argument — faol qo'ng'iroqning [CallSession] obyekti.
///
/// Qo'ng'iroq holatini ([callMetaProvider]) tinglaydi — o'zi so'rov
/// yubormaydi, faqat:
/// - pauza tugaydigan payt (`pause_expires_at`) + 1 s da holat qayta o'qiladi
///   (web: 5 daqiqalik pauza o'zi tugaydi va uchrashuv qolgan vaqti bilan
///   davom etadi);
/// - vaqt tugagach 1,5 s da ham qayta o'qiladi — backend qo'ng'iroqni yopgani
///   darhol bilinsin;
/// - 120 s qolganda bir marta ogohlantiradi ([CallClock.warnSeq], ohang va
///   tebranish); uzaytirilsa — yana.
///
/// Qo'ng'iroq Live Activity'siga (orol, ekran qulfi) teskari sanoq va pauza
/// shu yerdan beriladi ([CallLiveActivity.setClock]).
final callClockProvider = NotifierProvider.autoDispose.family<CallClockController, CallClock, CallSession>(
  CallClockController.new,
);

class CallClockController extends Notifier<CallClock> {
  CallClockController(this.session);

  final CallSession session;

  /// Pauza tugagach holat shuncha keyin o'qiladi (web `ms + 1000`).
  static const pauseReadDelay = Duration(seconds: 1);

  /// Pauza tugashini kutish chegarasi (web `5 * 60_000`).
  static const pauseReadCap = Duration(minutes: 5);

  /// Vaqt tugagach holat shuncha keyin o'qiladi.
  static const endReadDelay = Duration(milliseconds: 1500);

  Timer? _warnTimer;
  Timer? _pauseTimer;
  Timer? _endTimer;

  /// Ogohlantirish hali aytilmagan (uzaytirilsa — yana yoqiladi).
  bool _armed = true;

  DateTime _now() => ref.read(callRoomNowProvider)();

  @override
  CallClock build() {
    ref.onDispose(_cancel);
    ref.listen<CallInfo?>(callMetaProvider(session), (_, info) => _apply(info));
    listenSelf((_, next) => CallLiveActivity.of(session)?.setClock(next));
    final first = CallClock.derive(ref.read(callMetaProvider(session)), CallClock.none, _now());
    // Taymerlar va Live Activity — qurilish tugagach (holat o'rnatilgan bo'lsin).
    Future.microtask(() {
      if (!ref.mounted) return;
      _arm(state);
      CallLiveActivity.of(session)?.setClock(state);
    });
    return first;
  }

  void _apply(CallInfo? info) {
    if (!ref.mounted) return;
    final next = CallClock.derive(info, state, _now());
    if (next != state) state = next;
    _arm(next);
  }

  void _cancel() {
    _warnTimer?.cancel();
    _pauseTimer?.cancel();
    _endTimer?.cancel();
    _warnTimer = null;
    _pauseTimer = null;
    _endTimer = null;
  }

  void _arm(CallClock c) {
    _cancel();
    if (!c.timed) {
      _armed = true;
      return;
    }
    final now = _now();
    if (c.paused) {
      final until = c.pauseUntil;
      if (until != null) {
        var wait = until.difference(now) + pauseReadDelay;
        if (wait < pauseReadDelay) wait = pauseReadDelay;
        if (wait > pauseReadCap) wait = pauseReadCap;
        _pauseTimer = Timer(wait, _reread);
      }
      return;
    }
    final end = c.endsAt;
    if (end == null) return;
    final left = c.secondsLeft(now);
    if (left > CallClock.rearmAbove) _armed = true;
    if (_armed && left > 0) {
      final warnIn = end.subtract(const Duration(seconds: CallClock.warnAt)).difference(now);
      if (warnIn <= Duration.zero) {
        // Kech kirdik (yoki shu lahzada o'tdi) — darhol.
        scheduleMicrotask(_warn);
      } else {
        _warnTimer = Timer(warnIn, _warn);
      }
    }
    final endIn = end.difference(now) + endReadDelay;
    _endTimer = Timer(endIn.isNegative ? endReadDelay : endIn, _reread);
  }

  void _warn() {
    if (!ref.mounted || !_armed) return;
    final c = state;
    if (!c.timed || c.paused) return;
    final left = c.secondsLeft(_now());
    if (left <= 0 || left > CallClock.warnAt) return;
    _armed = false;
    state = c.withWarning();
    final tones = ref.read(callTonesProvider);
    unawaited(tones.tone(CallTone.warning));
    unawaited(tones.vibrate(CallVibration.alert));
  }

  void _reread() {
    if (!ref.mounted) return;
    unawaited(ref.read(callMetaProvider(session).notifier).refresh());
  }
}
