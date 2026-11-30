import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/call_system.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/missed_calls.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';

/// Jiringlash bosqichi: `ringing → accepting → accepted | declined | over`.
///
/// [over] — jiringlash men javob bermasdan tugadi; sababi
/// [RingState.endReason]: 60 s javobsiz ([RingEndReason.missed]), chaqiruvchi
/// qo'ydi ([RingEndReason.cancelled]), boshqa qurilmada qabul/rad
/// ([RingEndReason.answeredElsewhere] / [RingEndReason.declinedElsewhere]) yoki
/// noma'lum ([RingEndReason.gone]).
enum RingPhase { ringing, accepting, accepted, declined, over }

class RingState {
  const RingState({
    required this.phase,
    required this.callerName,
    required this.isMeeting,
    this.error,
    this.endReason,
    this.avatarUrl = '',
    this.deadline,
  });

  final RingPhase phase;
  final String callerName;
  final bool isMeeting;

  /// Qabul qilishdagi xato (jiringlash davom etadi).
  final Object? error;

  /// Jiringlash nega tugadi (tugaganda; oldin — null).
  final RingEndReason? endReason;

  /// Chaqiruvchi rasmi ('' — bosh harflar).
  final String avatarUrl;

  /// Shu paytgacha javob bo'lmasa — javobsiz qo'ng'iroq (mahalliy vaqt).
  final DateTime? deadline;

  /// Jiringlash tugadi (qabul, rad yoki [RingPhase.over]).
  bool get isClosed => phase == RingPhase.accepted || phase == RingPhase.declined || phase == RingPhase.over;

  /// Javobsiz qo'ng'iroq bo'lib tugadi ("Javobsiz qo'ng'iroq — X").
  bool get isMissed => phase == RingPhase.over && (endReason?.isMissed ?? false);

  RingState copyWith({
    RingPhase? phase,
    String? callerName,
    bool? isMeeting,
    Object? error,
    bool clearError = false,
    RingEndReason? endReason,
    String? avatarUrl,
  }) => RingState(
    phase: phase ?? this.phase,
    callerName: callerName ?? this.callerName,
    isMeeting: isMeeting ?? this.isMeeting,
    error: clearError ? null : (error ?? this.error),
    endReason: endReason ?? this.endReason,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    deadline: deadline,
  );
}

/// Kiruvchi qo'ng'iroq — telefon kabi:
/// - boshlanishida ohang ([CallTones.ringtone]: Android — telefonning o'z
///   qo'ng'iroq ohangi, iPhone — tizimnikiga o'xshash) va tebranish; Android'da
///   kiruvchi qo'ng'iroq bildirishnomasi ro'yxatga olinadi ([CallNotify]:
///   ilova fonda bo'lsa — to'liq ekranli qo'ng'iroq oynasi). Tizim qo'ng'iroq
///   UI'si ko'rsatsa ([CallSystem.systemUiActive]) — ilova jiringlamaydi;
/// - "Qabul qilish" bosilishi, rad etish va har qanday tugash bilan — ohang va
///   bildirishnoma DARHOL to'xtaydi;
/// - [RingRules.ringTimeout] (60 s) javob bo'lmasa — [RingPhase.over]
///   ([RingEndReason.missed]); chaqiruvchi qo'ysa — [RingEndReason.cancelled];
///   ikkalasida ham javobsiz qo'ng'iroq yoziladi ([missedCallsProvider]);
/// - qabul: join-token → [CallSession] (xato — jiringlash davom etadi, ohang
///   qaytadi; 60 s o'tib ketgan bo'lsa — javobsiz);
/// - rad etish: `PATCH .../participants/{me} {status: declined}`;
/// - boshqa joyda hal bo'lganini kuzatish: `call.*` hodisalari,
///   `GET .../calls/{call}` (har 15 s, socket qayta ulanganda); uni o'qib
///   bo'lmasa (403 — xona a'zosi emasman) — `GET /calls/invited`; kuzatuvchi
///   jiringlashni yopsa — bu ham. Fondagi GET'lar 403 da sessiyaga hodisa
///   yubormaydi ([ApiClient.withSilentForbidden]).
///
/// Jiringlash davomida `IncomingCallListener` uni tirik ushlaydi (ekran
/// ko'rinmasa ham — ilova fonda, qulf ostida).
final incomingRingProvider = NotifierProvider.autoDispose.family<IncomingRingController, RingState, IncomingCall>(
  IncomingRingController.new,
);

class IncomingRingController extends Notifier<RingState> {
  IncomingRingController(this.call);

  final IncomingCall call;

  static const recheckEvery = Duration(seconds: 15);

  /// Jiringlash boshlangach ohang shuncha vaqtdan keyin bir marta qayta
  /// so'raladi: oldingi qo'ng'iroq endigina tugagan bo'lsa (kutishdagi qo'ng'iroq
  /// oddiy jiringlashga o'tdi), uning ovoz yo'li bo'shaguncha telefon ohangni
  /// chalmaydi (Android — `MODE_IN_COMMUNICATION`, iOS — suhbat ovozida past).
  static const reassertAfter = Duration(seconds: 2);

  bool _checking = false;

  /// Qo'ng'iroq yo'li yo'q (404/405) — qayta so'ralmaydi.
  bool _recheckOff = false;

  /// `GET call` 403 berdi (xona a'zosi emasman) — holat `/calls/invited` dan.
  bool _viaInvites = false;
  bool _askedInvites = false;

  /// Jiringlash tugadi (bir marta) — ohang qayta yoqilmaydi.
  bool _closed = false;
  Timer? _timeout;

  /// 60 s o'tdi (qabul qilinayotgan paytda bo'lsa — natijasi hal qiladi).
  bool _timedOut = false;
  late DateTime _deadline;

  late CallTones _tones;
  late CallNotify _notify;
  late CallSystem _system;

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  String get _me => ref.read(sessionProvider).user?.id ?? '';

  @override
  RingState build() {
    _tones = ref.read(callTonesProvider);
    _notify = ref.read(callNotifyProvider);
    _system = ref.read(callSystemProvider);
    final socket = ref.read(userSocketProvider);
    final events = socket.events.listen(_onEvent);
    final reconnect = socket.reconnected.listen((_) => unawaited(recheck()));
    final timer = Timer.periodic(recheckEvery, (_) => unawaited(recheck()));
    final reassert = Timer(reassertAfter, () {
      if (_ringing && !_system.systemUiActive) unawaited(_tones.ringtone(true));
    });
    _deadline = DateTime.now().add(RingRules.ringTimeout);
    _timeout = Timer(RingRules.ringTimeout, _onTimeout);
    // Kuzatuvchi shu jiringlashni yopdi (masalan `/calls/invited` da bu qo'ng'iroq
    // endi kutilmayapti yoki foydalanuvchi almashdi) — ekran ham yopiladi.
    ref.listen<IncomingCall?>(incomingCallWatcherProvider, (prev, next) {
      if (prev == call && next != call && _ringing) {
        _end(RingPhase.over, ref.read(incomingCallWatcherProvider.notifier).endReasonOf(call.callId));
      }
    });
    // Shu qo'ng'iroq boshqa yo'l bilan ochildi (chatdagi karta, `?join=`,
    // bildirishnoma) — jiringlash jim tugaydi (javob berildi).
    ref.listen<String?>(activeCallProvider.select((c) => c?.session.sessionId), (_, id) {
      if (id != null && id == call.callId && _ringing) _end(RingPhase.over, RingEndReason.answeredElsewhere);
    });
    ref.onDispose(() {
      events.cancel();
      reconnect.cancel();
      timer.cancel();
      reassert.cancel();
      _timeout?.cancel();
      _timeout = null;
      // Ekransiz yopildi (jiringlash hali tugamagan) — ovoz qolib ketmasin.
      if (!_closed) {
        _closed = true;
        _silence();
      }
    });
    _alert(call.callerName);
    Future.microtask(recheck);
    return RingState(
      phase: RingPhase.ringing,
      callerName: call.callerName,
      isMeeting: call.isMeeting,
      avatarUrl: call.callerAvatarUrl,
      deadline: _deadline,
    );
  }

  bool get _ringing => ref.mounted && state.phase == RingPhase.ringing;

  /// Ohang, tebranish va (Android) kiruvchi qo'ng'iroq bildirishnomasi.
  void _alert(String name) {
    if (_system.systemUiActive) return;
    unawaited(_tones.ringtone(true));
    unawaited(_tones.vibrate(CallVibration.ring));
    _showNotification(name);
  }

  /// Bildirishnoma (shu `callId` qayta — faqat matn yangilanadi).
  void _showNotification(String name) {
    if (_system.systemUiActive) return;
    final left = (_deadline.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    unawaited(
      _notify.showIncoming(
        callId: call.callId,
        roomId: call.roomId,
        video: call.isVideo,
        title: call.title,
        caller: name,
        kind: call.kind,
        timeoutSec: left,
      ),
    );
  }

  /// Ohang, tebranish va bildirishnoma darhol to'xtaydi.
  void _silence() {
    unawaited(_tones.stopAll());
    unawaited(_notify.cancel(call.callId));
  }

  void _onTimeout() {
    _timeout = null;
    _timedOut = true;
    // Qabul qilinayotgan bo'lsa — natijasi hal qiladi ([accept]).
    if (_ringing) _end(RingPhase.over, RingEndReason.missed);
  }

  /// Jiringlash tugadi (bir marta): ovoz to'xtaydi, kuzatuvchi yopadi
  /// (qayta jiringlamaydi), javobsiz bo'lsa — yozuv.
  void _end(RingPhase phase, RingEndReason? reason) {
    if (!ref.mounted || _closed) return;
    final why = reason ?? RingEndReason.gone;
    _closed = true;
    _timeout?.cancel();
    _timeout = null;
    _silence();
    // Android: qulf ustida ochilgan ilova (to'liq ekranli jiringlash) endi qulf
    // ortiga qaytadi — qo'ng'iroq bo'lmadi (javob berilgan qo'ng'iroqni
    // `accept` va qo'ng'iroq xosti boshqaradi).
    if (ref.read(activeCallProvider) == null) unawaited(_notify.holdOverLock(false));
    state = state.copyWith(phase: phase, endReason: why);
    if (why.isMissed) {
      ref
          .read(missedCallsProvider.notifier)
          .record(
            missedCallOf(call, at: DateTime.now(), callerName: state.callerName, timedOut: why == RingEndReason.missed),
          );
    }
    // Oxirida: kuzatuvchi yopgach tinglovchi boshqaruvchini qo'yib yuboradi.
    ref.read(incomingCallWatcherProvider.notifier).settle(call.callId, reason: why);
  }

  void _onEvent(Map<String, dynamic> e) {
    if (!_ringing) return;
    if (!RingRules.settleEvents.contains(str(e['event']))) return;
    if (RingRules.eventCallId(e) != call.callId) return;
    final me = _me;
    if (RingRules.eventDone(e, me)) _end(RingPhase.over, RingRules.eventEndReason(e, me));
  }

  /// Qo'ng'iroq hali faolmi va men hali taklif qilinganmanmi; tashkilotchi
  /// ismini, rasmini va uchrashuv turini aniqlaydi. Ilova qayta ochilganda ham
  /// chaqiriladi.
  ///
  /// `GET call` 403 bersa (uchrashuvga taklif qilingan, lekin xona a'zosi
  /// emasman) — shu va keyingi tekshiruvlar `/calls/invited` orqali; 404/405 —
  /// to'xtaydi (jiringlashni socket, kuzatuvchi va 60 s yopadi);
  /// 401/5xx/tarmoq — keyingi tekshiruvda yana.
  Future<void> recheck() async {
    if (_checking || _recheckOff || !_ringing) return;
    _checking = true;
    try {
      if (_viaInvites) {
        await _checkInvites();
        return;
      }
      final info = await ApiClient.withSilentForbidden(() => _repo.call(call.roomId, call.callId));
      if (!_ringing) return;
      final me = _me;
      final mine = info.participant(me)?.status ?? '';
      if (RingRules.done(info.status, mine)) {
        _end(RingPhase.over, RingRules.endReason(info.status, mine));
        return;
      }
      _learn(name: info.hostName, avatar: _callerAvatar(info), meeting: RingRules.meetingOf(info, me));
    } on ApiError catch (e) {
      if (e.isForbidden) {
        _viaInvites = true;
        if (_ringing) state = state.copyWith(isMeeting: true);
        await _checkInvites();
      } else if (e.status == 404 || e.status == 405) {
        _recheckOff = true;
      }
    } finally {
      _checking = false;
    }
    if (_ringing && state.callerName.isEmpty) await _nameFromInvites();
  }

  /// Chaqiruvchi (tashkilotchi) rasmi.
  String _callerAvatar(CallInfo info) {
    final byId = call.callerUserId.isEmpty ? null : info.participant(call.callerUserId);
    if (byId != null && byId.avatarUrl.isNotEmpty) return byId.avatarUrl;
    for (final p in info.participants) {
      if (p.isHost && p.avatarUrl.isNotEmpty) return p.avatarUrl;
    }
    return '';
  }

  /// Yangi bilingan ism va rasm (bor qiymat almashtirilmaydi) va turi —
  /// [meeting] berilsa (`GET call` — aniq manba) shu: hodisa yoki ro'yxat
  /// bo'yicha taxmin to'g'rilanadi. Ism birinchi marta bilinsa — bildirishnoma
  /// matni ham yangilanadi.
  void _learn({String name = '', String avatar = '', bool? meeting}) {
    if (!_ringing) return;
    final s = state;
    final newName = s.callerName.isEmpty && name.isNotEmpty;
    final next = s.copyWith(
      callerName: newName ? name : null,
      avatarUrl: s.avatarUrl.isEmpty && avatar.isNotEmpty ? avatar : null,
      isMeeting: meeting ?? s.isMeeting,
    );
    if (next.callerName == s.callerName && next.avatarUrl == s.avatarUrl && next.isMeeting == s.isMeeting) return;
    state = next;
    if (newName) _showNotification(name);
  }

  /// `GET /calls/invited` dagi shu qo'ng'iroq qatori: endi kutilmayotgan bo'lsa —
  /// jiringlash tugadi; ism bo'lmasa — undan. Xatolar e'tiborsiz (keyingi
  /// tekshiruvda yana).
  Future<void> _checkInvites() async {
    try {
      final list = await ApiClient.withSilentForbidden(_repo.invited);
      if (!_ringing) return;
      for (final c in list) {
        if (c.callId != call.callId) continue;
        if (RingRules.inviteDone(c)) {
          _end(RingPhase.over, RingRules.inviteEndReason(c));
        } else {
          _learn(name: c.callerName);
        }
        return;
      }
    } on ApiError {
      // Tarmoq yoki ruxsat — keyingi tekshiruvda.
    }
  }

  Future<void> _nameFromInvites() async {
    if (_askedInvites || _viaInvites) return;
    _askedInvites = true;
    try {
      for (final c in await ApiClient.withSilentForbidden(_repo.invited)) {
        if (c.callId == call.callId && c.callerName.isNotEmpty) {
          _learn(name: c.callerName);
          return;
        }
      }
    } on ApiError {
      // Ism topilmasa "Kimdir".
    }
  }

  /// Qabul: ohang darhol to'xtaydi, join-token → [CallSession]. Xato bo'lsa
  /// null va [RingState.error] — jiringlash (ohang ham) davom etadi; 60 s
  /// o'tib ketgan bo'lsa — javobsiz.
  Future<CallSession?> accept() async {
    if (!_ringing) return null;
    // Android: telefon qulfi ustida ochilgan ilova qo'ng'iroq davomida ham qulf
    // ustida qolsin — ohang to'xtashidan OLDIN (aks holda ilova qulf ortiga
    // tushar, mikrofon xizmati boshlanmas edi). Kanal xabarlari tartib bilan.
    unawaited(_notify.holdOverLock(true));
    _silence();
    state = state.copyWith(phase: RingPhase.accepting, clearError: true);
    try {
      final session = await _repo.join(
        roomId: call.roomId,
        callId: call.callId,
        callType: call.callType,
        title: state.callerName.isNotEmpty ? state.callerName : call.title,
      );
      if (!ref.mounted || state.phase != RingPhase.accepting) return null;
      if (!session.canJoin) {
        _resume(StateError('join_token_empty'));
        return null;
      }
      _closed = true;
      _timeout?.cancel();
      _timeout = null;
      state = state.copyWith(phase: RingPhase.accepted, endReason: RingEndReason.accepted);
      ref.read(incomingCallWatcherProvider.notifier).settle(call.callId, reason: RingEndReason.accepted);
      return session;
    } catch (e) {
      if (ref.mounted && state.phase == RingPhase.accepting) _resume(e);
      return null;
    }
  }

  /// Qabul qilib bo'lmadi: jiringlash qaytadi (ohang bilan) yoki — vaqt
  /// tugagan bo'lsa — javobsiz.
  void _resume(Object error) {
    if (_timedOut) {
      state = state.copyWith(phase: RingPhase.ringing, error: error);
      _end(RingPhase.over, RingEndReason.missed);
      return;
    }
    state = state.copyWith(phase: RingPhase.ringing, error: error);
    _alert(state.callerName);
  }

  /// Rad etish: karta darhol yopiladi, ohang to'xtaydi, so'rov fonda (xatosi
  /// e'tiborsiz).
  void decline() {
    if (!ref.mounted || (state.phase != RingPhase.ringing && state.phase != RingPhase.accepting)) return;
    _end(RingPhase.declined, RingEndReason.declined);
    final me = _me;
    // Eng yaxshi urinish: xato (403 ham) sessiyaga xabar bermaydi.
    if (me.isNotEmpty) unawaited(ApiClient.withSilentForbidden(() => _repo.decline(call.roomId, call.callId, me)));
  }
}
