import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Kutilayotgan taklif: `GET /calls/invited` elementi (socket hodisasi
/// tushib qolsa zaxira). Ro'yxatda tugagan va men boshlagan qo'ng'iroqlar ham
/// bor (`status` — mening holatim, `call_status` — qo'ng'iroqniki).
///
/// Web: `listInvitedCalls` (`lib/services/backend.ts`).
class InvitedCall {
  const InvitedCall({
    required this.roomId,
    required this.callId,
    required this.callType,
    required this.title,
    required this.callerName,
    required this.status,
    required this.callStatus,
    required this.autoEndAt,
    this.callerUserId = '',
    this.ringing,
    this.ringStartedAt,
    this.ringExpiresAt,
  });

  final String roomId;
  final String callId;

  /// `audio` | `video` (boshqa qiymat — video).
  final String callType;
  final String title;
  final String callerName;

  /// Chaqiruvchi (tashkilotchi) ID si; o'zim boshlagan qo'ng'iroq jiringlamaydi.
  final String callerUserId;

  /// Ishtirokchi holati: `invited` | `joined` | ...
  final String status;

  /// Qo'ng'iroq holati: `active` | `ended` | ...
  final String callStatus;
  final DateTime? autoEndAt;

  /// Hozir jiringlayaptimi (backend 2026-11-23: `ringing`; null — aytilmagan,
  /// eski javob). `false` — jiringlash vaqti tugagan: qayta jiringlatilmaydi.
  final bool? ringing;

  /// Jiringlash boshlangan va tugaydigan payt (`ring_started_at`, `ring_expires_at` = +60 s).
  final DateTime? ringStartedAt;
  final DateTime? ringExpiresAt;

  /// Javob kutilayotgan jonli taklif: qo'ng'iroq `active` yoki `ringing`
  /// (chat ham ikkalasini jonli deydi), men hali `invited` va backend
  /// jiringlash tugadi demagan (`ringing: false` — qayta jiringlamaydi).
  bool get isPending => _live.contains(callStatus) && status == 'invited' && ringing != false;

  static const _live = {'active', 'ringing'};

  factory InvitedCall.fromJson(Map<String, dynamic> j) => InvitedCall(
    roomId: str(j['room_id']).trim(),
    callId: str(pick(j, const ['call_id', 'id'])).trim(),
    callType: str(j['call_type']).trim().toLowerCase() == 'audio' ? 'audio' : 'video',
    title: str(j['title']).trim(),
    callerName: str(j['caller_name']).trim(),
    callerUserId: str(j['caller_user_id']).trim(),
    status: str(j['status']).trim().toLowerCase(),
    callStatus: str(pick(j, const ['call_status', 'status'])).trim().toLowerCase(),
    autoEndAt: dateOf(j['auto_end_at']),
    ringing: j['ringing'] is bool ? j['ringing'] as bool : null,
    ringStartedAt: dateOf(j['ring_started_at']),
    ringExpiresAt: dateOf(j['ring_expires_at']),
  );
}
