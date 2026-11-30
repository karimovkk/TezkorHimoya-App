import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_limits.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_permissions.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_quality.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_recording_state.dart';

/// Qo'ng'iroq holati: `GET /secure-chats/{room}/calls/{call}` (CallSessionOut);
/// pauza, davom ettirish va uzaytirish javoblari ham shu shaklda.
///
/// Web: `normCall` va `normCallLimits` (`lib/services/backend.ts`): holat,
/// ishtirokchilar, tashkilotchi ruxsatlari, vaqt chegarasi, pauza va
/// uzaytirish, yozib olish kelishuvi, hujjat konteksti, sifat siyosati.
class CallInfo {
  const CallInfo({
    required this.id,
    required this.workId,
    required this.roomId,
    required this.callerUserId,
    required this.callType,
    required this.title,
    required this.status,
    required this.participants,
    required this.maxDurationMinutes,
    required this.autoEndAt,
    required this.remainingSeconds,
    required this.quality,
    this.paused = false,
    this.permissions = CallPermissions.none,
    this._limits,
    this.recording = CallRecordingState.none,
    this.documentRequestId = '',
    this.documentLawyerRecordId = '',
    this.startedAt,
    this.endedAt,
    this.raw = const {},
  });

  final String id;
  final String workId;
  final String roomId;
  final String callerUserId;

  /// `audio` | `video`.
  final String callType;
  final String title;

  /// `active` | `ringing` | `ended` | `cancelled` | `expired` ...
  final String status;
  final List<CallParticipant> participants;
  final int maxDurationMinutes;
  final DateTime? autoEndAt;
  final int remainingSeconds;
  final CallQuality? quality;

  /// Uchrashuv to'xtatilgan (pauza): LiveKit'ga hech narsa e'lon qilinmaydi.
  /// Web: `normCallLimits` (`paused`). Pauza tugashi (`pause_expires_at`)
  /// pauzadagi 3 soniyalik so'rov bilan bilinadi.
  final bool paused;

  /// Tashkilotchi amallari (taklif, ovozsiz qilish, chiqarish, tugatish).
  final CallPermissions permissions;

  final CallLimits? _limits;

  /// Vaqt, pauza va uzaytirish. Qo'lda yasalgan [CallInfo] da (berilmagan
  /// bo'lsa) yuqoridagi vaqt maydonlaridan olinadi.
  CallLimits get limits =>
      _limits ??
      CallLimits(
        maxDurationMinutes: maxDurationMinutes,
        autoEndAt: autoEndAt,
        remainingSeconds: remainingSeconds,
        paused: paused,
      );

  /// Yozib olish kelishuvi (`recording_status`, `recording_*_by_user_id`).
  final CallRecordingState recording;

  /// Hujjat so'rovi uchrashuvi (bo'sh — boshqa qo'ng'iroq).
  final String documentRequestId;
  final String documentLawyerRecordId;

  /// Qo'ng'iroq boshlangan va tugagan payt (server; UTC).
  final DateTime? startedAt;
  final DateTime? endedAt;

  /// To'liq javob — kelajakdagi maydonlar uchun. Maxfiy kalitlarsiz: tokenlar,
  /// LiveKit ulanish ma'lumoti va kirish havolasi bu yerda saqlanmaydi
  /// ([secretKey]) — tasodifan log qilinsa ham chiqib ketmasin. Ulanish
  /// ma'lumoti faqat `CallSession` da.
  final Map<String, dynamic> raw;

  /// [raw] dan olib tashlanadigan kalitlar: `token` va `*_token`
  /// (`access_token` …), `livekit*` (`livekit`, `livekit_url`, `livekit_room`,
  /// `livekit_token`) va `join_url`.
  static bool secretKey(String key) {
    final k = key.toLowerCase();
    return k == 'token' || k.endsWith('_token') || k.startsWith('livekit') || k == 'join_url';
  }

  /// Qo'ng'iroq tugaganmi (web `CallRoom`: ended/cancelled/expired).
  bool get isOver => const {'ended', 'cancelled', 'expired'}.contains(status);

  /// "Ishtirokchilar · N" ro'yxati: chiqarilgan, rad etgan va chiqib
  /// ketganlarsiz (web `activeRoster`).
  List<CallParticipant> get roster => [
    for (final p in participants)
      if (p.inRoster) p,
  ];

  /// Uzaytirish faqat tashkilotchiga va faqat vaqti cheklangan uchrashuvda
  /// (web `canExtend`: `permissions.canEnd && maxDurationMinutes > 0`).
  bool get canExtend => permissions.canEnd && limits.maxDurationMinutes > 0;

  CallParticipant? participant(String userId) {
    for (final p in participants) {
      if (p.userId == userId) return p;
    }
    return null;
  }

  /// Tashkilotchi (yoki chaqiruvchi) ismi.
  String get hostName {
    for (final p in participants) {
      if (p.role == 'host' && p.name.isNotEmpty) return p.name;
    }
    final caller = participant(callerUserId);
    return caller?.name ?? '';
  }

  factory CallInfo.fromJson(Map<String, dynamic> j) {
    final limits = CallLimits.fromJson(j);
    return CallInfo(
      id: str(j['id']).trim(),
      workId: str(j['work_id']).trim(),
      roomId: str(j['room_id']).trim(),
      callerUserId: str(j['caller_user_id']).trim(),
      callType: str(j['call_type']).trim().toLowerCase(),
      title: str(j['title']).trim(),
      status: str(j['status']).trim().toLowerCase(),
      participants: mapList(j['participants'], CallParticipant.fromJson),
      maxDurationMinutes: limits.maxDurationMinutes,
      autoEndAt: limits.autoEndAt,
      remainingSeconds: limits.remainingSeconds,
      quality: CallQuality.fromJson(j['quality_policy']),
      paused: limits.paused,
      permissions: CallPermissions.fromJson(j['permissions']),
      limits: limits,
      recording: CallRecordingState.fromCall(j),
      documentRequestId: str(j['document_request_id']).trim(),
      documentLawyerRecordId: str(j['document_lawyer_record_id']).trim(),
      startedAt: dateOf(j['started_at']),
      endedAt: dateOf(j['ended_at']),
      raw: Map<String, dynamic>.unmodifiable({
        for (final e in j.entries)
          if (!secretKey(e.key)) e.key: e.value,
      }),
    );
  }
}
