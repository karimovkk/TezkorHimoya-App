import 'package:flutter/foundation.dart' show immutable, setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_limits.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';

/// Tashkilotchi amali (xato va "bajarilmoqda" holatlari shu bo'yicha).
enum CallHostAction { pause, resume, freeExtend, invite, mute, remove, endMeeting }

/// Amal natijasi.
enum CallHostResult {
  /// Bajarildi.
  done,

  /// Avvalgisi hali tugamagan — yuborilmadi.
  busy,

  /// Bu amal hisobga yopiq yoki backendda yo'q (403/404/405): tugma yo'qoladi.
  gone,

  /// Qisqa uzaytirish allaqachon ishlatilgan (409): tugma yo'qoladi.
  spent,

  /// Boshqa xato ([CallHostState.error]) — "Qayta urinish".
  failed,
}

/// Tashkilotchi amallari holati (web `CallRoom.tsx`: `pauseGone`, `dropPerm`,
/// `extBusy`, `inviteBusy`).
@immutable
class CallHostState {
  const CallHostState({
    this.busy = const {},
    this.dropped = const {},
    this.pauseGone = false,
    this.freeGone = false,
    this.freeSpent = false,
    this.failed,
    this.error,
    this.busyPeople = const {},
    this.removed = const {},
  });

  /// Bajarilayotgan amallar.
  final Set<CallHostAction> busy;

  /// 403 bilan olib tashlangan ruxsatlar: `invite`, `mute`, `kick`, `end`.
  final Set<String> dropped;

  /// Pauza backendda yo'q yoki ruxsat berilmadi — tugma yo'q.
  final bool pauseGone;

  /// Qisqa uzaytirish yo'li yo'q (404/405) — tugma yo'q.
  final bool freeGone;

  /// Qisqa uzaytirish ishlatilgan (409).
  final bool freeSpent;

  /// Oxirgi muvaffaqiyatsiz amal va xatosi (ekranda "Qayta urinish").
  final CallHostAction? failed;
  final Object? error;

  /// Ovozi o'zgartirilayotgan yoki chiqarilayotgan qatnashchilar.
  final Set<String> busyPeople;

  /// Chiqarilgan (javob kelguncha ro'yxatda ko'rsatilmaydi).
  final Set<String> removed;

  bool isBusy(CallHostAction a) => busy.contains(a);

  /// [a] amalining xatosi (boshqasiniki emas).
  Object? errorOf(CallHostAction a) => failed == a ? error : null;

  CallHostState copyWith({
    Set<CallHostAction>? busy,
    Set<String>? dropped,
    bool? pauseGone,
    bool? freeGone,
    bool? freeSpent,
    CallHostAction? failed,
    Object? error,
    bool clearError = false,
    Set<String>? busyPeople,
    Set<String>? removed,
  }) => CallHostState(
    busy: busy ?? this.busy,
    dropped: dropped ?? this.dropped,
    pauseGone: pauseGone ?? this.pauseGone,
    freeGone: freeGone ?? this.freeGone,
    freeSpent: freeSpent ?? this.freeSpent,
    failed: clearError ? null : (failed ?? this.failed),
    error: clearError ? null : (error ?? this.error),
    busyPeople: busyPeople ?? this.busyPeople,
    removed: removed ?? this.removed,
  );

  @override
  bool operator ==(Object other) =>
      other is CallHostState &&
      setEquals(other.busy, busy) &&
      setEquals(other.dropped, dropped) &&
      other.pauseGone == pauseGone &&
      other.freeGone == freeGone &&
      other.freeSpent == freeSpent &&
      other.failed == failed &&
      other.error == error &&
      setEquals(other.busyPeople, busyPeople) &&
      setEquals(other.removed, removed);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(busy),
    Object.hashAllUnordered(dropped),
    pauseGone,
    freeGone,
    freeSpent,
    failed,
    error,
    Object.hashAllUnordered(busyPeople),
    Object.hashAllUnordered(removed),
  );
}

/// Taklif natijasi: [failed] — yuborilmaganlar ("N ta taklif yuborilmadi ·
/// Qayta urinish"; ular tanlovda qoladi).
typedef CallInviteOutcome = ({CallHostResult result, List<String> failed});

/// Tashkilotchi amallari. Argument — faol qo'ng'iroqning [CallSession] obyekti.
///
/// Web `CallRoom.tsx` qoidalari: pauza (`POST …/pause {minutes: 5, reason:
/// ''}`, `POST …/resume {}`), qisqa uzaytirish (`…/free-extend`, bir marta,
/// 409 — ishlatilgan), ovozsiz qilish
/// (`PATCH …/participants/{user} {mic_enabled}`), chiqarish (`{status:
/// removed}`), taklif (`POST …/participants`, navbat bilan). Amal javobidagi
/// holat ([CallInfo]) qo'ng'iroq boshqaruvchisiga beriladi
/// ([CallMetaController.apply]); 403 — o'sha ruxsat ekrandan olinadi.
final callHostToolsProvider = NotifierProvider.autoDispose.family<CallHostToolsController, CallHostState, CallSession>(
  CallHostToolsController.new,
);

class CallHostToolsController extends Notifier<CallHostState> {
  CallHostToolsController(this.session);

  final CallSession session;

  @override
  CallHostState build() => const CallHostState();

  CallActionsRepository get _repo => ref.read(callActionsRepositoryProvider);
  CallMetaController get _meta => ref.read(callMetaProvider(session).notifier);
  CallInfo? get _info => ref.read(callMetaProvider(session));
  String get _room => session.roomId ?? '';
  String get _call => session.sessionId;

  bool _start(CallHostAction a) {
    if (!ref.mounted || state.busy.contains(a) || _room.isEmpty || _call.isEmpty) return false;
    state = state.copyWith(busy: {...state.busy, a}, clearError: true);
    return true;
  }

  void _end(CallHostAction a) {
    if (ref.mounted) state = state.copyWith(busy: {...state.busy}..remove(a));
  }

  void _fail(CallHostAction a, Object e) {
    if (ref.mounted) state = state.copyWith(failed: a, error: e);
  }

  void _drop(String permission) {
    if (ref.mounted) state = state.copyWith(dropped: {...state.dropped, permission});
  }

  /// Xato matnini yopish (oyna yopildi).
  void clearError() {
    if (ref.mounted && state.failed != null) state = state.copyWith(clearError: true);
  }

  /// Pauza yoki davom ettirish (hozirgi holatga qarab).
  Future<CallHostResult> togglePause() async {
    final resuming = _info?.limits.paused ?? false;
    final action = resuming ? CallHostAction.resume : CallHostAction.pause;
    if (state.isBusy(CallHostAction.pause) || state.isBusy(CallHostAction.resume) || !_start(action)) {
      return CallHostResult.busy;
    }
    try {
      final info = resuming ? await _repo.resume(_room, _call) : await _repo.pause(_room, _call);
      if (ref.mounted) _meta.apply(info);
      return CallHostResult.done;
    } on ApiError catch (e) {
      // Backendda yo'q yoki bu hisobniki emas — tugma ekrandan olinadi.
      if (e.isForbidden || e.isNotFound || e.isRouteMissing) {
        if (ref.mounted) state = state.copyWith(pauseGone: true);
        return CallHostResult.gone;
      }
      _fail(action, e);
      return CallHostResult.failed;
    } finally {
      _end(action);
    }
  }

  /// Qisqa uzaytirish ([CallLimits.freeExtensionMinutes], bir marta).
  Future<CallHostResult> extendFree() async {
    if (!_start(CallHostAction.freeExtend)) return CallHostResult.busy;
    final minutes = _info?.limits.freeExtensionMinutes ?? CallLimits.defaultFreeMinutes;
    try {
      final info = await _repo.freeExtend(_room, _call, minutes: minutes);
      if (ref.mounted) _meta.apply(info);
      return CallHostResult.done;
    } on ApiError catch (e) {
      // Faqat haqiqiy 409 — ishlatilgan; tarmoq xatosi tugmani olmaydi.
      if (e.isConflict) {
        if (ref.mounted) state = state.copyWith(freeSpent: true);
        return CallHostResult.spent;
      }
      if (e.isForbidden) {
        _drop('end');
        return CallHostResult.gone;
      }
      if (e.isNotFound || e.isRouteMissing) {
        if (ref.mounted) state = state.copyWith(freeGone: true);
        return CallHostResult.gone;
      }
      _fail(CallHostAction.freeExtend, e);
      return CallHostResult.failed;
    } finally {
      _end(CallHostAction.freeExtend);
    }
  }

  /// Boshqa qatnashchining mikrofoni ([enabled] false — ovozsiz qilish).
  Future<CallHostResult> setMic(String userId, {required bool enabled}) async {
    final id = userId.trim();
    if (id.isEmpty || state.busyPeople.contains(id) || !_start(CallHostAction.mute)) return CallHostResult.busy;
    state = state.copyWith(busyPeople: {...state.busyPeople, id});
    try {
      await _repo.setParticipantMic(_room, _call, id, enabled: enabled);
      if (ref.mounted) await _meta.refresh();
      return CallHostResult.done;
    } on ApiError catch (e) {
      if (e.isForbidden) {
        _drop('mute');
        return CallHostResult.gone;
      }
      _fail(CallHostAction.mute, e);
      return CallHostResult.failed;
    } finally {
      if (ref.mounted) state = state.copyWith(busyPeople: {...state.busyPeople}..remove(id));
      _end(CallHostAction.mute);
    }
  }

  /// Uchrashuvdan chiqarish (tasdiq oynasidan keyin). Javob kelguncha
  /// ro'yxatda ko'rinmaydi (web: darhol olib tashlaydi).
  Future<CallHostResult> remove(String userId) async {
    final id = userId.trim();
    if (id.isEmpty || state.busyPeople.contains(id) || !_start(CallHostAction.remove)) return CallHostResult.busy;
    state = state.copyWith(busyPeople: {...state.busyPeople, id}, removed: {...state.removed, id});
    var ok = false;
    try {
      await _repo.removeParticipant(_room, _call, id);
      ok = true;
      if (ref.mounted) await _meta.refresh();
      return CallHostResult.done;
    } on ApiError catch (e) {
      if (e.isForbidden) {
        _drop('kick');
        if (ref.mounted) await _meta.refresh();
        return CallHostResult.gone;
      }
      _fail(CallHostAction.remove, e);
      return CallHostResult.failed;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(
          busyPeople: {...state.busyPeople}..remove(id),
          removed: ok ? state.removed : ({...state.removed}..remove(id)),
        );
      }
      _end(CallHostAction.remove);
    }
  }

  /// Bir nechta odamni taklif qilish (navbat bilan). 403 — taklif bu
  /// hisobniki emas (tugma yo'qoladi); boshqa xato — o'sha odamlar
  /// [CallInviteOutcome.failed] da.
  Future<CallInviteOutcome> invite(List<String> userIds) async {
    if (userIds.isEmpty || !_start(CallHostAction.invite)) return (result: CallHostResult.busy, failed: userIds);
    try {
      final r = await _repo.inviteAll(_room, _call, userIds);
      if (r.refused) {
        _drop('invite');
        return (result: CallHostResult.gone, failed: r.failed);
      }
      if (ref.mounted && r.sent.isNotEmpty) await _meta.refresh();
      if (r.failed.isNotEmpty) {
        _fail(CallHostAction.invite, ApiError(0, message: ApiError.networkError));
        return (result: CallHostResult.failed, failed: r.failed);
      }
      return (result: CallHostResult.done, failed: const <String>[]);
    } finally {
      _end(CallHostAction.invite);
    }
  }

  /// Uchrashuvni hamma uchun tugatish — chaqiruvchi bo'lmagan tashkilotchi
  /// uchun (`POST …/end`); chaqiruvchi esa oddiy "Tugatish" bilan tugatadi.
  Future<CallHostResult> endMeeting() async {
    if (!_start(CallHostAction.endMeeting)) return CallHostResult.busy;
    try {
      await _repo.endMeeting(_room, _call);
      return CallHostResult.done;
    } on ApiError catch (e) {
      if (e.isForbidden) {
        _drop('end');
        return CallHostResult.gone;
      }
      _fail(CallHostAction.endMeeting, e);
      return CallHostResult.failed;
    } finally {
      _end(CallHostAction.endMeeting);
    }
  }
}

/// "Yana" oynasi va ishtirokchilar ro'yxati uchun tashkilotchi imkoniyatlari
/// (ruxsatlar 403 bilan olinganlari chiqarilgan holda).
@immutable
class CallHostView {
  const CallHostView({
    this.loaded = false,
    this.caller = false,
    this.approver = false,
    this.canInvite = false,
    this.canMute = false,
    this.canKick = false,
    this.canEnd = false,
    this.showPause = false,
    this.paused = false,
    this.canExtend = false,
    this.freeOffered = false,
    this.freeMinutes = CallLimits.defaultFreeMinutes,
    this.multiParty = false,
  });

  /// Qo'ng'iroq holati o'qilgan (xona a'zosi).
  final bool loaded;

  /// Men chaqiruvchiman (oddiy "Tugatish" — hamma uchun).
  final bool caller;

  /// Men advokat/yurist yoki xodimman (mijoz emas).
  final bool approver;

  final bool canInvite;
  final bool canMute;
  final bool canKick;

  /// Uchrashuvni hamma uchun tugatish (pauza va uzaytirish ham shunga bog'liq).
  final bool canEnd;

  /// "Pauza" / "Davom ettirish" ko'rsatiladi.
  final bool showPause;
  final bool paused;

  /// Vaqti cheklangan uchrashuvni uzaytirish mumkin (tashkilotchi).
  final bool canExtend;
  final bool freeOffered;
  final int freeMinutes;

  /// Ikki kishidan ko'p (tashkilotchi "O'zim chiqish" qila oladi — uchrashuv
  /// qolganlar uchun davom etadi).
  final bool multiParty;

  /// Hech qanday tashkilotchi amali yo'q.
  bool get none => !canInvite && !canMute && !canKick && !canEnd;

  @override
  bool operator ==(Object other) =>
      other is CallHostView &&
      other.loaded == loaded &&
      other.caller == caller &&
      other.approver == approver &&
      other.canInvite == canInvite &&
      other.canMute == canMute &&
      other.canKick == canKick &&
      other.canEnd == canEnd &&
      other.showPause == showPause &&
      other.paused == paused &&
      other.canExtend == canExtend &&
      other.freeOffered == freeOffered &&
      other.freeMinutes == freeMinutes &&
      other.multiParty == multiParty;

  @override
  int get hashCode => Object.hash(
    loaded,
    caller,
    approver,
    canInvite,
    canMute,
    canKick,
    canEnd,
    showPause,
    paused,
    canExtend,
    freeOffered,
    freeMinutes,
    multiParty,
  );
}

/// Tashkilotchi imkoniyatlari (web: `canExtend`, `canPause`, `showPause`).
///
/// Tashqi advokat va yurist (2026-11-21, MOBILE §6: `meetings.manage` yo'q —
/// [canStartCallsFor] yolg'on) qo'ng'iroqqa hech kimni taklif qila olmaydi:
/// "Odam qo'shish" ko'rsatilmaydi, server `can_invite` desa ham (taklif faqat
/// buyurtma mijoziga ruxsat etiladi, mijoz esa allaqachon qo'ng'iroqda).
final callHostViewProvider = Provider.autoDispose.family<CallHostView, CallSession>((ref, session) {
  final info = ref.watch(callMetaProvider(session));
  final host = ref.watch(callHostToolsProvider(session));
  final approver = ref.watch(sessionProvider.select((s) => s.user != null && !s.user!.isClient));
  final external = ref.watch(sessionProvider.select((s) => s.isSeller && !canStartCallsFor(s)));
  if (info == null) return CallHostView(caller: session.isCaller, approver: approver);
  final p = info.permissions;
  final lim = info.limits;
  final canEnd = p.canEnd && !host.dropped.contains('end');
  final canPause = !host.pauseGone && canEnd && approver;
  final canExtend = canEnd && lim.maxDurationMinutes > 0;
  final people = {
    for (final x in info.participants)
      if (x.userId.isNotEmpty) x.userId,
  };
  return CallHostView(
    loaded: true,
    caller: session.isCaller,
    approver: approver,
    canInvite: p.canInvite && !host.dropped.contains('invite') && !external,
    canMute: p.canMute && !host.dropped.contains('mute'),
    canKick: p.canKick && !host.dropped.contains('kick'),
    canEnd: canEnd,
    showPause: canPause,
    paused: lim.paused,
    canExtend: canExtend,
    freeOffered: canExtend && lim.freeExtensionOffered && !host.freeSpent && !host.freeGone,
    freeMinutes: lim.freeExtensionMinutes,
    multiParty: people.length > 2,
  );
});
