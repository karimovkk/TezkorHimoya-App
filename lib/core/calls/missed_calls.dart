import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/session_controller.dart';

/// Javobsiz qo'ng'iroq: menga jiringladi, men javob bermadim (60 s o'tdi yoki
/// chaqiruvchi qo'yib qo'ydi). Chatdagi "Javobsiz qo'ng'iroq · 14:05 · Qayta
/// qo'ng'iroq" qatori va xabar ("Javobsiz qo'ng'iroq — X") shundan.
///
/// Yadroda (2026-11-21): yozadi qo'ng'iroq bo'limi (jiringlash), o'qiydi chat
/// bo'limi — bo'limlar bir-birini import qilmaydi.
@immutable
class MissedCall {
  const MissedCall({
    required this.roomId,
    required this.callId,
    required this.callType,
    required this.at,
    this.callerName = '',
    this.callerUserId = '',
    this.title = '',
    this.isMeeting = false,
    this.isSupport = false,
    this.timedOut = false,
  });

  /// Chat xonasi ("Qayta qo'ng'iroq" — shu xonada).
  final String roomId;
  final String callId;

  /// `audio` | `video`.
  final String callType;

  /// Jiringlash tugagan payt (mahalliy vaqt).
  final DateTime at;
  final String callerName;
  final String callerUserId;
  final String title;
  final bool isMeeting;

  /// Yordam xizmati (operator) qo'ng'irog'i.
  final bool isSupport;

  /// 60 s javob bo'lmadi (false — chaqiruvchi qo'ydi).
  final bool timedOut;

  bool get isVideo => callType == 'video';
}

/// Shu sessiyadagi javobsiz qo'ng'iroqlar — eng yangisi birinchi, `call_id`
/// bo'yicha bir martadan, ko'pi bilan [MissedCallsController.keep] ta.
/// Hisob almashsa — bo'shaydi. Xotirada (ilova qayta ochilsa — yo'q; chatdagi
/// qator unda `GET /secure-chats/{room}/calls` tarixidan).
///
/// Yozadi: kiruvchi qo'ng'iroq boshqaruvchisi va qo'ng'iroq paytidagi ikkinchi
/// qo'ng'iroq. Xabarni `IncomingCallListener` ko'rsatadi (yangi yozuv
/// qo'shilganda), chat xonasi o'z qo'ng'iroq kartasini "Javobsiz" qiladi.
final missedCallsProvider = NotifierProvider<MissedCallsController, List<MissedCall>>(MissedCallsController.new);

class MissedCallsController extends Notifier<List<MissedCall>> {
  static const keep = 50;

  @override
  List<MissedCall> build() {
    // Hisob almashsa (yoki chiqilsa) — boshqa hisobniki ko'rinmasin.
    ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null));
    return const [];
  }

  /// Javobsiz qo'ng'iroqni qo'shadi (o'sha `call_id` qayta — e'tiborsiz).
  void record(MissedCall call) {
    if (!ref.mounted || call.callId.isEmpty || state.any((m) => m.callId == call.callId)) return;
    final next = [call, ...state];
    state = List.unmodifiable(next.length > keep ? next.sublist(0, keep) : next);
  }

  /// [roomId] xonasidagilar (eng yangisi birinchi).
  List<MissedCall> inRoom(String roomId) => [
    for (final m in state)
      if (m.roomId == roomId) m,
  ];

  /// Ko'rildi yoki qayta qo'ng'iroq qilindi — xonadagi yozuvlar olib tashlanadi.
  void clearRoom(String roomId) {
    if (!state.any((m) => m.roomId == roomId)) return;
    state = List.unmodifiable([
      for (final m in state)
        if (m.roomId != roomId) m,
    ]);
  }
}
