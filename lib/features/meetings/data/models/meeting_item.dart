import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `GET /calls/invited` qatori — shu hisob tashkil qilgan yoki taklif qilingan
/// har bir uchrashuv va qo'ng'iroq (tashkilotchining ham ishtirokchi yozuvi
/// bor). Tugagan va bekor qilinganlari ham keladi.
///
/// Web: `loadHistory` (`components/chat/MeetingLauncher.tsx` 257-281).
class MeetingItem {
  const MeetingItem({
    required this.roomId,
    required this.callId,
    required this.callType,
    required this.title,
    required this.callerName,
    required this.callerUserId,
    required this.status,
    required this.callStatus,
    this.startedAt,
    this.autoEndAt,
    this.endedAt,
    this.durationSeconds = 0,
    this.participantCount = 0,
    this.canStartNow,
  });

  /// Secure-chat xonasi (qo'ng'iroq shu xonada).
  final String roomId;
  final String callId;

  /// `audio` | `video` (boshqa qiymat — video).
  final String callType;
  final String title;

  /// Tashkilotchi (chaqiruvchi).
  final String callerName;
  final String callerUserId;

  /// MENING ishtirokchi holatim: `invited` | `joined` | `left` | `declined` |
  /// `removed` | `kicked` (kichik harfda).
  final String status;

  /// Uchrashuv holati: `active` | `scheduled` | `ended` | `cancelled` |
  /// `expired` | … (kichik harfda).
  final String callStatus;

  /// Boshlangan (rejalashtirilganda — boshlanishi kerak bo'lgan) vaqt.
  final DateTime? startedAt;
  final DateTime? autoEndAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final int participantCount;

  /// `can_start_now` (null — backend aytmagan).
  final bool? canStartNow;

  bool get isAudio => callType == 'audio';

  /// Davomiylik: `duration_seconds`, bo'lmasa tugash − boshlanish (web `secondsOf`).
  int get seconds {
    if (durationSeconds > 0) return durationSeconds;
    final a = startedAt;
    final b = endedAt;
    if (a == null || b == null || !b.isAfter(a)) return 0;
    return b.difference(a).inSeconds;
  }

  factory MeetingItem.fromJson(Map<String, dynamic> j) {
    final duration = numOf(pick(j, const ['duration_seconds', 'duration_sec']));
    final count = intOf(pick(j, const ['participant_count', 'participants_count']));
    final start = j['can_start_now'];
    return MeetingItem(
      roomId: str(pick(j, const ['room_id', 'secure_chat_room_id', 'chat_room_id'])).trim(),
      callId: str(pick(j, const ['call_id', 'id', 'call_session_id'])).trim(),
      callType: str(j['call_type']).trim().toLowerCase() == 'audio' ? 'audio' : 'video',
      title: str(j['title']).trim(),
      callerName: str(pick(j, const ['caller_name', 'host_name', 'creator_name'])).trim(),
      callerUserId: str(pick(j, const ['caller_user_id', 'host_user_id', 'creator_user_id'])).trim(),
      status: str(j['status']).trim().toLowerCase(),
      callStatus: str(pick(j, const ['call_status', 'status'])).trim().toLowerCase(),
      startedAt: dateOf(pick(j, const ['started_at', 'scheduled_at', 'starts_at'])),
      autoEndAt: dateOf(j['auto_end_at']),
      endedAt: dateOf(j['ended_at']),
      durationSeconds: duration > 0 ? duration.round() : 0,
      participantCount: count > 0 ? count : listOf(j['participants']).length,
      canStartNow: start is bool ? start : null,
    );
  }

  /// Javob ro'yxati: yalang massiv yoki `items` / `data` / `calls` ichida;
  /// xona va qo'ng'iroq ID siz qatorlar tashlanadi.
  static List<MeetingItem> parseList(Object? body) => [
    for (final m in mapList(listFrom(body, const ['items', 'data', 'calls']), MeetingItem.fromJson))
      if (m.roomId.isNotEmpty && m.callId.isNotEmpty) m,
  ];
}
