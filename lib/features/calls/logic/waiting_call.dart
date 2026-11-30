import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/missed_calls.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';

/// Qo'ng'iroq paytida kelgan ikkinchi qo'ng'iroq.
@immutable
class WaitingCall {
  const WaitingCall({required this.call, required this.since, this.busy = false});

  final IncomingCall call;

  /// Kelgan payt.
  final DateTime since;

  /// "Tugatib qabul qilish" bajarilmoqda (tugmalar o'chiq).
  final bool busy;

  WaitingCall copyWith({bool? busy, IncomingCall? call}) =>
      WaitingCall(call: call ?? this.call, since: since, busy: busy ?? this.busy);
}

/// Band paytidagi (qo'ng'iroq davom etayotganda) ikkinchi kiruvchi qo'ng'iroq —
/// telefondagi "kutishdagi qo'ng'iroq" kabi. Kapsulani qo'ng'iroq xosti
/// ko'rsatadi: "Rad etish" ([decline]) va "Qabul qilish · hozirgisi tugaydi"
/// ([endAndAccept]).
///
/// - Kelganda: bir marta qisqa tebranish va suhbat ovozida ikki qisqa signal
///   ([CallTone.warning]), har [beepEvery] da takrorlanadi;
/// - [RingRules.ringTimeout] (60 s) javob bo'lmasa — javobsiz qo'ng'iroq;
/// - chaqiruvchi qo'ysa yoki boshqa qurilmada hal bo'lsa (`call.*`
///   hodisalari, `GET /calls/invited` — [checkInvites]) — yopiladi;
/// - hozirgi qo'ng'iroq tugasa (hali javob berilmagan bo'lsa) — oddiy
///   jiringlashga o'tadi (to'liq ekran);
/// - bir vaqtda bitta (keyingisi — kuzatuvchining navbatdagi so'rovida).
///
/// Chaqiruvchiga "band" signali yuborilmaydi (backendda bunday holat yo'q).
final waitingCallProvider = NotifierProvider<WaitingCallController, WaitingCall?>(WaitingCallController.new);

class WaitingCallController extends Notifier<WaitingCall?> {
  /// Signal takrorlanishi (telefondagi qo'ng'iroq kutish signali kabi).
  static const beepEvery = Duration(seconds: 5);

  Timer? _timeout;
  Timer? _beep;
  StreamSubscription<Map<String, dynamic>>? _events;
  String _me = '';

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  CallTones get _tones => ref.read(callTonesProvider);

  @override
  WaitingCall? build() {
    _me = ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id ?? '' : ''));
    // Hozirgi qo'ng'iroq tugadi, kutishdagisiga hali javob berilmagan — oddiy
    // jiringlash (telefon kabi).
    ref.listen<ActiveCall?>(activeCallProvider, (prev, next) {
      if (prev != null && next == null) scheduleMicrotask(_promote);
    });
    ref.onDispose(_stop);
    return null;
  }

  /// Kuzatuvchi beradi: qo'ng'iroq davom etayotganda kelgan jiringlash.
  void offer(IncomingCall call) {
    if (!ref.mounted || _me.isEmpty || state != null) return;
    state = WaitingCall(call: call, since: DateTime.now());
    _timeout = Timer(RingRules.ringTimeout, () => _end(RingEndReason.missed));
    unawaited(_tones.vibrate(CallVibration.alert));
    unawaited(_tones.tone(CallTone.warning));
    _beep = Timer.periodic(beepEvery, (_) => unawaited(_tones.tone(CallTone.warning)));
    _events = ref.read(userSocketProvider).events.listen(_onEvent, onError: (Object _) {});
  }

  /// Rad etish: kapsula darhol yopiladi, `PATCH .../participants/{me}
  /// {status: declined}` fonda (xatosi, 403 ham — jim).
  void decline() {
    final cur = state;
    if (cur == null || cur.busy) return;
    _end(RingEndReason.declined);
    final me = _me;
    if (me.isNotEmpty) {
      unawaited(ApiClient.withSilentForbidden(() => _repo.decline(cur.call.roomId, cur.call.callId, me)));
    }
  }

  /// Hozirgi qo'ng'iroqni tugatib (signal va `leave`/`end`, ko'pi bilan
  /// [ActiveCallController.hangUpLimit]), kutishdagisini qabul qiladi
  /// (join-token → qo'ng'iroq ekrani). Qabul qilib bo'lmasa — oddiy
  /// jiringlashga o'tadi ("Qabul qilish" yana bosilsa bo'ladi). null — qabul
  /// qilinmadi.
  Future<CallSession?> endAndAccept() async {
    final cur = state;
    if (cur == null || cur.busy) return null;
    _stopSignals();
    state = cur.copyWith(busy: true);
    await ref.read(activeCallProvider.notifier).hangUp();
    if (!ref.mounted || state?.call != cur.call) return null;
    CallSession session;
    try {
      session = await _repo.join(
        roomId: cur.call.roomId,
        callId: cur.call.callId,
        callType: cur.call.callType,
        title: cur.call.callerName.isNotEmpty ? cur.call.callerName : cur.call.title,
      );
    } catch (_) {
      if (ref.mounted && state?.call == cur.call) _promoteNow(cur.call);
      return null;
    }
    if (!ref.mounted || state?.call != cur.call) return null;
    if (!session.canJoin) {
      _promoteNow(cur.call);
      return null;
    }
    _clear();
    ref.read(incomingCallWatcherProvider.notifier).settle(cur.call.callId, reason: RingEndReason.accepted);
    unawaited(ref.read(activeCallProvider.notifier).open(session));
    return session;
  }

  /// Kuzatuvchining `GET /calls/invited` natijasi: kutishdagi qo'ng'iroq
  /// endi kutilmayapti (tugadi, boshqa qurilmada javob/rad) — yopiladi.
  void checkInvites(List<InvitedCall> list) {
    final cur = state;
    if (cur == null || cur.busy) return;
    for (final c in list) {
      if (c.callId != cur.call.callId) continue;
      if (RingRules.inviteDone(c)) _end(RingRules.inviteEndReason(c));
      return;
    }
  }

  void _onEvent(Map<String, dynamic> e) {
    final cur = state;
    if (cur == null || cur.busy) return;
    if (!RingRules.settleEvents.contains(str(e['event']))) return;
    if (RingRules.eventCallId(e) != cur.call.callId) return;
    if (RingRules.eventDone(e, _me)) _end(RingRules.eventEndReason(e, _me));
  }

  /// Hozirgi qo'ng'iroq tugadi: kutishdagisi oddiy jiringlashga o'tadi.
  void _promote() {
    final cur = state;
    if (!ref.mounted || cur == null || cur.busy || ref.read(activeCallProvider) != null) return;
    _promoteNow(cur.call);
  }

  void _promoteNow(IncomingCall call) {
    _clear();
    ref.read(incomingCallWatcherProvider.notifier).ringNow(call);
  }

  /// Kutish tugadi ([reason]): kuzatuvchiga aytiladi (qayta jiringlamaydi),
  /// javobsiz bo'lsa — yozuv.
  void _end(RingEndReason reason) {
    final cur = state;
    if (cur == null || !ref.mounted) return;
    _clear();
    ref.read(incomingCallWatcherProvider.notifier).settle(cur.call.callId, reason: reason);
    if (reason.isMissed) {
      ref
          .read(missedCallsProvider.notifier)
          .record(missedCallOf(cur.call, at: DateTime.now(), timedOut: reason == RingEndReason.missed));
    }
  }

  void _clear() {
    _stop();
    if (ref.mounted) state = null;
  }

  void _stopSignals() {
    _timeout?.cancel();
    _timeout = null;
    _beep?.cancel();
    _beep = null;
  }

  void _stop() {
    _stopSignals();
    final events = _events;
    _events = null;
    if (events != null) unawaited(events.cancel());
  }
}
