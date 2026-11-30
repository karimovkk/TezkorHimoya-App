import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/ringing_call.dart' show settledRingsProvider;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';

/// Butun ilova bo'yicha kiruvchi qo'ng'iroqlar kuzatuvchisi. Holat — hozir
/// jiringlayotgan qo'ng'iroq (yoki null). `IncomingCallListener` holat
/// o'zgarganda jiringlashni ko'rsatadi (ilova ichidagi ekran, Android'da fonda —
/// bildirishnoma).
///
/// Web: `components/portal/IncomingCallWatcher.tsx`:
/// - `/ws/users/me` dagi `call.incoming` / `call.invited` (bir xil payload) —
///   backend ularni faqat qo'ng'iroqqa TAKLIF QILINGANLARGA yuboradi (chat
///   qo'ng'irog'ida ham: ilova suhbatdoshni `participant_user_ids` bilan
///   taklif qiladi — `ChatRoomController.startCall`);
/// - operator yordam suhbatidan qilgan qo'ng'iroq: `support.call_created`
///   (yoki `notification.created` ichida — `data.event`; web `support.ts`);
/// - taklifsiz xona qo'ng'irog'i (web chatining sarlavhasidagi tugmalar, eski
///   ilova): bilvosita belgi ([RingRules.hintOf] — xonaga yozilgan qo'ng'iroq
///   qatori, `call.created`, `call.participant_invited`, `meeting_invite`) →
///   [RingRules.hintDelay] → `GET call` ([RingRules.fromCallInfo]). Avval bu
///   yo'l yo'q edi: bunday qo'ng'iroq faqat o'sha chat ochiq turganda chiqardi;
/// - zaxira: `GET /calls/invited` har 15 soniyada, ilova ochilganda, socket
///   qayta ulanganda va `*.meeting_created` / `express_call_started` da;
///   qatordagi qo'ng'iroq turi (uchrashuv yoki qo'ng'iroq) `GET call` bilan;
/// - qo'ng'iroq ID bo'yicha takrorlar tashlanadi; hal bo'lgani
///   ([settle]) chat kartasida ham qayta chiqmaydi ([settledRingsProvider]).
///
/// Qo'ng'iroq davom etayotganda ([activeCallProvider]) kelgan jiringlash —
/// kutishdagi qo'ng'iroq ([waitingCallProvider]): telefondagidek kapsula,
/// "Rad etish" yoki "Tugatib qabul qilish".
///
/// Zaxira so'rov o'chmaydi: 401/403/429/5xx/tarmoq — vaqtinchalik (30 s, 1 daq,
/// 2 daq… kutib qayta), faqat yo'l yo'q bo'lsa (404/405/501) shu sessiyada
/// to'xtaydi. 403 sessiyaga hodisa yubormaydi ([ApiClient.withSilentForbidden]).
/// Jiringlash turganda so'rov uni tekshiradi: ro'yxatda bu qo'ng'iroq endi
/// kutilmayotgan bo'lsa (tugagan, boshqa qurilmada qabul/rad etilgan) — yopiladi.
final incomingCallWatcherProvider = NotifierProvider<IncomingCallWatcher, IncomingCall?>(IncomingCallWatcher.new);

class IncomingCallWatcher extends Notifier<IncomingCall?> {
  static const pollEvery = Duration(seconds: 15);

  /// Vaqtinchalik xatodan keyingi birinchi kutish; har xatoda ikki baravar,
  /// [retryMax] gacha.
  static const retryFirst = Duration(seconds: 30);
  static const retryMax = Duration(minutes: 2);

  /// Qabul qilingan, rad etilgan yoki hal bo'lgan qo'ng'iroqlar.
  final _dismissed = <String>{};

  /// Hal bo'lgan jiringlashlar sababi (`call_id` → sabab).
  final _endReasons = <String, RingEndReason>{};

  /// Bilvosita belgi bo'yicha tekshirilayotgan qo'ng'iroqlar ([_checkHint]).
  final _checking = <String>{};
  bool _foreground = true;
  bool _polling = false;
  bool _pollOff = false;

  /// Ketma-ket vaqtinchalik xatolar soni va qayta urinish taymeri (shu vaqtda
  /// davriy so'rov kutadi).
  int _failures = 0;
  Timer? _retry;

  /// `build` raqami: foydalanuvchi almashgach eski so'rov natijasi tashlanadi.
  int _gen = 0;
  String _me = '';

  CallsRepository get _repo => ref.read(callsRepositoryProvider);

  /// Faqat mijoz va advokat/yurist uchun (xodimlar `/use-web` da).
  static String _ringableUser(SessionState s) {
    final u = s.user;
    if (!s.isSignedIn || u == null) return '';
    return (u.isClient || u.isSeller) ? u.id : '';
  }

  @override
  IncomingCall? build() {
    _me = ref.watch(sessionProvider.select(_ringableUser));
    _gen++;
    // Yangi foydalanuvchi (yoki qayta kirish) — zaxira so'rov qayta yoqiladi.
    _pollOff = false;
    _polling = false;
    _failures = 0;
    _endReasons.clear();
    _checking.clear();
    if (_me.isEmpty) return null;
    final socket = ref.watch(userSocketProvider);
    final events = socket.events.listen(_onEvent);
    final reconnect = socket.reconnected.listen((_) => unawaited(poll()));
    // Qayta urinish kutilayotganda davriy so'rov o'tkazib yuboriladi.
    final timer = Timer.periodic(pollEvery, (_) {
      if (_retry == null) unawaited(poll());
    });
    ref.onDispose(() {
      events.cancel();
      reconnect.cancel();
      timer.cancel();
      _retry?.cancel();
      _retry = null;
    });
    Future.microtask(poll);
    return null;
  }

  /// Ilova old fonga qaytdi (darhol tekshiradi) yoki orqa fonga o'tdi.
  void setForeground(bool value) {
    _foreground = value;
    if (value) unawaited(poll());
  }

  /// Qo'ng'iroq boshlandi (boshqaruvchisi qurildi): u o'zi jiringlamaydi.
  void callStarted(String callId) => _dismissed.add(callId);

  /// Qo'ng'iroq boshqaruvchisi yopildi.
  void callEnded(String callId) => _dismissed.add(callId);

  /// Jiringlash tugadi (qabul, rad, javobsiz, boshqa joyda hal bo'ldi).
  /// [dismiss] — shu qo'ng'iroq qayta jiringlamasin (chatdagi kartasi ham
  /// qayta chiqmasin — [settledRingsProvider]); [reason] — nega ([endReasonOf]).
  void settle(String callId, {bool dismiss = true, RingEndReason? reason}) {
    if (dismiss) {
      _dismissed.add(callId);
      if (ref.mounted) ref.read(settledRingsProvider.notifier).add(callId);
    }
    if (reason != null) _endReasons[callId] = reason;
    if (ref.mounted && state?.callId == callId) state = null;
  }

  /// Hal bo'lgan jiringlash sababi (null — noma'lum).
  RingEndReason? endReasonOf(String callId) => _endReasons[callId];

  /// Kutishdagi qo'ng'iroq oddiy jiringlashga o'tadi (hozirgi qo'ng'iroq
  /// tugadi): band tekshiruvisiz. false — boshqasi jiringlayapti yoki u hal
  /// bo'lgan.
  bool ringNow(IncomingCall call) {
    if (!ref.mounted || _me.isEmpty || !call.isValid || _dismissed.contains(call.callId) || state != null) {
      return false;
    }
    state = call;
    return true;
  }

  /// Qo'ng'iroq davom etmoqda (ekran yopiq — kapsula holatida ham). Faqat
  /// [activeCallProvider]: avval boshqaruvchi (LiveKit) yopilguncha ham "band"
  /// sanalardi — qo'ng'iroq ekrani yopilayotgan paytda kelgan jiringlash
  /// kutishdagi qo'ng'iroq bo'lib qolar (hozirgi qo'ng'iroq allaqachon tugagani
  /// uchun hech qachon jiringlamas) edi. Ovoz yo'li bo'shashini jiringlash
  /// boshqaruvchisi o'zi kutadi (`IncomingRingController.reassertAfter`).
  bool get _busy => ref.read(activeCallProvider) != null;

  void _onEvent(Map<String, dynamic> e) {
    if (!ref.mounted) return;
    final event = str(e['event']);
    if (RingRules.inviteNudges.contains(event)) {
      unawaited(poll());
      return;
    }
    if (RingRules.ringEvents.contains(event)) {
      _present(RingRules.fromRingEvent(e, _me));
      return;
    }
    if (event == RingRules.supportCallEvent || event == 'notification.created') {
      final support = RingRules.fromSupportEvent(e, _me);
      if (support != null) {
        _present(support);
        return;
      }
    }
    if (RingRules.settleEvents.contains(event)) {
      final current = state;
      if (current != null && RingRules.eventCallId(e) == current.callId && RingRules.eventDone(e, _me)) {
        settle(current.callId, reason: RingRules.eventEndReason(e, _me));
      }
      return;
    }
    final hint = RingRules.hintOf(e, _me);
    if (hint != null) unawaited(_checkHint(hint));
  }

  /// Shu qo'ng'iroq hali jiringlatilishi mumkin: hal bo'lmagan, hozir
  /// jiringlamayapti, men uning ichida emasman va u kutishda emas.
  bool _ringable(String callId) {
    if (_me.isEmpty || _dismissed.contains(callId) || state?.callId == callId) return false;
    if (ref.read(activeCallProvider)?.session.sessionId == callId) return false;
    return ref.read(waitingCallProvider)?.call.callId != callId;
  }

  /// Bilvosita belgi ([RingRules.hintOf]) — taklifsiz xona qo'ng'irog'i ham
  /// hamma sahifada jiringlasin. [RingRules.hintDelay] kutiladi (shu orada
  /// `call.incoming` kelsa — u jiringlatadi, so'rov ketmaydi), keyin
  /// `GET call` ([RingRules.fromCallInfo]: jonli, yangi, chaqiruvchi men emas,
  /// men hali javob bermaganman). 403 — xona a'zosi emasman (uchrashuvga
  /// taklif): `GET /calls/invited`. Boshqa xato — e'tiborsiz (zaxira so'rov bor).
  Future<void> _checkHint(({String roomId, String callId}) hint) async {
    final callId = hint.callId;
    if (_checking.contains(callId) || !_ringable(callId)) return;
    final gen = _gen;
    _checking.add(callId);
    try {
      await Future<void>.delayed(RingRules.hintDelay);
      if (!_current(gen) || !_ringable(callId)) return;
      final info = await ApiClient.withSilentForbidden(() => _repo.call(hint.roomId, callId));
      if (!_current(gen)) return;
      _present(RingRules.fromCallInfo(info, _me, roomId: hint.roomId, callId: callId, now: DateTime.now()));
    } on ApiError catch (e) {
      if (_current(gen) && e.isForbidden) unawaited(poll());
    } catch (_) {
      // Tarmoq yoki buzilgan javob — `GET /calls/invited` zaxirasi bor.
    } finally {
      if (gen == _gen) _checking.remove(callId);
    }
  }

  void _present(IncomingCall? call) {
    if (call == null || !ref.mounted || _me.isEmpty) return;
    if (_dismissed.contains(call.callId)) return;
    final active = ref.read(activeCallProvider);
    // Hozirgi qo'ng'iroqning o'zi (qabul qilindi, backend hali "invited" deydi).
    if (active != null && active.session.sessionId == call.callId) return;
    if (_busy) {
      ref.read(waitingCallProvider.notifier).offer(call);
      return;
    }
    // Bir vaqtda bitta jiringlash.
    if (state != null) return;
    state = call;
  }

  /// `GET /calls/invited`: hech narsa jiringlamayotgan bo'lsa — birinchi faol,
  /// javob kutilayotgan taklif (qo'ng'iroq paytida — kutishdagi qo'ng'iroq);
  /// jiringlayotgan bo'lsa — u hali kutilyaptimi. Ilova qaytishi, socket
  /// qayta ulanishi va hodisalar chaqiradi (qayta urinish kutilayotgan bo'lsa
  /// ham darhol).
  Future<void> poll() async {
    if (_pollOff || _polling || !_foreground || _me.isEmpty || !ref.mounted) return;
    final gen = _gen;
    _polling = true;
    try {
      final list = await ApiClient.withSilentForbidden(_repo.invited);
      if (!_current(gen)) return;
      _failures = 0;
      _retry?.cancel();
      _retry = null;
      ref.read(waitingCallProvider.notifier).checkInvites(list);
      final ringing = state;
      if (ringing != null) {
        _settleIfAnswered(list, ringing);
        return;
      }
      final waiting = ref.read(waitingCallProvider)?.call.callId;
      final active = ref.read(activeCallProvider)?.session.sessionId;
      for (final c in list) {
        if (!c.isPending || c.roomId.isEmpty || c.callId.isEmpty || _dismissed.contains(c.callId)) continue;
        if (c.callerUserId.isNotEmpty && c.callerUserId == _me) continue;
        if (c.callId == waiting || c.callId == active) continue;
        final meeting = await _kindOf(c);
        if (!_current(gen)) return;
        if (meeting == null) {
          // Ro'yxat kechikdi: qo'ng'iroq tugagan yoki men javob berganman.
          _dismissed.add(c.callId);
          continue;
        }
        _present(IncomingCall.fromInvite(c, isMeeting: meeting));
        break;
      }
    } on ApiError catch (e) {
      if (!_current(gen)) return;
      if (e.status == 404 || e.status == 405 || e.status == 501) {
        // Yo'l yo'q — bu sessiyada qayta so'ralmaydi.
        _pollOff = true;
      } else {
        _backOff(gen);
      }
    } catch (_) {
      if (_current(gen)) _backOff(gen);
    } finally {
      if (gen == _gen) _polling = false;
    }
  }

  bool _current(int gen) => ref.mounted && gen == _gen;

  /// Jiringlayotgan qo'ng'iroq ro'yxatda endi kutilmayapti — yopiladi. Ro'yxatda
  /// umuman yo'q bo'lsa hech narsa qilinmaydi (aniq emas; socket hodisasi,
  /// jiringlash ekranining o'z tekshiruvi va 60 s hal qiladi).
  void _settleIfAnswered(List<InvitedCall> list, IncomingCall ringing) {
    for (final c in list) {
      if (c.callId != ringing.callId) continue;
      if (RingRules.inviteDone(c)) settle(ringing.callId, reason: RingRules.inviteEndReason(c));
      return;
    }
  }

  /// Qatordagi taklif uchrashuvmi ([RingRules.meetingOf]: guruh) yoki oddiy
  /// qo'ng'iroqmi — `GET call` bo'yicha; uni o'qib bo'lmasa (403 — xona a'zosi
  /// emasman) — uchrashuv, boshqa xato — qo'ng'iroq (jiringlash tekshiruvi
  /// keyin aniqlaydi). null — `GET call` qo'ng'iroq tugagan yoki men allaqachon
  /// javob berganimni aytdi (jiringlamaydi).
  Future<bool?> _kindOf(InvitedCall c) async {
    try {
      final info = await ApiClient.withSilentForbidden(() => _repo.call(c.roomId, c.callId));
      if (RingRules.done(info.status, info.participant(_me)?.status ?? '')) return null;
      return RingRules.meetingOf(info, _me);
    } on ApiError catch (e) {
      return e.isForbidden;
    } catch (_) {
      return false;
    }
  }

  /// Vaqtinchalik xato (401/403/429/5xx/tarmoq): 30 s, 1 daq, keyin har 2 daqiqada.
  void _backOff(int gen) {
    _failures++;
    final seconds = min(retryMax.inSeconds, retryFirst.inSeconds << min(_failures - 1, 8));
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), () {
      _retry = null;
      if (_current(gen)) unawaited(poll());
    });
  }
}
