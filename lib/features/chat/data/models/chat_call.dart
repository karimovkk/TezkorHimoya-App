import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Qo'ng'iroq qatnashchisi (`participants[]`): kim va qaysi holatda
/// (`host`, `joined`, `left`, `declined`, `invited`, ...; kichik harfda).
typedef ChatCallMember = ({String userId, String status});

/// Xonadagi qo'ng'iroq (`GET/POST /secure-chats/{roomId}/calls`).
/// Web: `normCall` (backend.ts) — faqat chat uchun kerakli maydonlar;
/// to'liq javob [raw] da (LiveKit ma'lumoti `CallSession` ga beriladi).
class ChatCall {
  const ChatCall({
    required this.id,
    this.roomId = '',
    this.callerUserId = '',
    this.callType = '',
    this.title = '',
    this.status = '',
    this.startedAt,
    this.endedAt,
    this.livekitToken = '',
    this.durationSeconds = 0,
    this.members = const [],
    this.raw = const {},
  });

  final String id;
  final String roomId;
  final String callerUserId;

  /// `audio` | `video`.
  final String callType;
  final String title;

  /// `ringing` | `active` | `ended` | `cancelled` | `expired` | `completed` | `missed`.
  final String status;
  final DateTime? startedAt;
  final DateTime? endedAt;

  /// Yaratgan odam uchun javobda token keladi; boshqalar join-token so'raydi.
  final String livekitToken;

  /// Backend bergan davomiylik (`duration_seconds`, 0 — yo'q).
  final int durationSeconds;

  /// Ishtirokchilar. Chat qo'ng'irog'ida bu yerda chaqiruvchi va
  /// qo'shilganlar bo'ladi: xona a'zosi qo'shilmaguncha ro'yxatda yo'q.
  final List<ChatCallMember> members;
  final Map<String, dynamic> raw;

  /// Telefon kabi jiringlash muddati (egasi qarori, 2026-11-21): shundan
  /// keyin chatdagi kiruvchi qo'ng'iroq kartasi yopiladi.
  static const ringTimeout = Duration(seconds: 60);

  /// O'zim boshlagan, ichida boshqa hech kim yo'q faol qo'ng'iroq shuncha
  /// vaqtdan keyin "osilib qolgan" hisoblanadi: yangi qo'ng'iroqdan oldin
  /// tugatiladi (backend faol qo'ng'iroq bor xonada yangisini yaratmay,
  /// o'shani qaytaradi — hech kim jiringlamaydi).
  static const staleAfter = Duration(minutes: 2);

  static const liveStatuses = {'active', 'ringing'};
  static const terminalStatuses = {'ended', 'cancelled', 'expired', 'completed', 'missed'};

  /// Qatnashchi hozir qo'ng'iroq ichida.
  static const inCallStatuses = {'host', 'joined'};

  /// Qatnashchi qo'ng'iroqqa qo'shilgan (hozir yoki avval).
  static const answeredStatuses = {'host', 'joined', 'left', 'removed', 'kicked'};

  bool get isVideo => callType == 'video';
  bool get hasToken => livekitToken.isNotEmpty;

  /// Qo'shilish mumkin: holati `active` yoki `ringing`.
  bool get isLive => liveStatuses.contains(status.trim().toLowerCase());

  /// Tugagan: yakuniy holat yoki tugash vaqti bor.
  bool get isOver => endedAt != null || terminalStatuses.contains(status.trim().toLowerCase());

  /// Ishtirokchilar ro'yxatiga ishonsa bo'ladimi: unda chaqiruvchining o'zi
  /// bor. Bo'sh yoki chaqiruvchisiz ro'yxatdan "kim qo'shilmagan" degan
  /// xulosa chiqarilmaydi (javob berilgan qo'ng'iroq "javobsiz" bo'lib qolmasin).
  bool get rosterKnown => callerUserId.isNotEmpty && members.any((m) => m.userId == callerUserId);

  /// [userId] ning holati ('' — ro'yxatda yo'q).
  String statusOf(String userId) {
    if (userId.isEmpty) return '';
    for (final m in members) {
      if (m.userId == userId) return m.status;
    }
    return '';
  }

  /// [userId] qo'ng'iroqqa qo'shilgan (hozir yoki avval).
  bool answeredBy(String userId) => answeredStatuses.contains(statusOf(userId));

  /// Mendan boshqa birov hozir qo'ng'iroq ichida.
  bool othersInCall(String me) => members.any((m) => m.userId != me && inCallStatuses.contains(m.status));

  /// Mendan boshqa birov qo'ng'iroqqa qo'shilgan (hozir yoki avval).
  bool answeredByOthers(String me) => members.any((m) => m.userId != me && answeredStatuses.contains(m.status));

  /// Gaplashilgan vaqt: `duration_seconds`, bo'lmasa boshlanish va tugash orasi.
  Duration? get talkDuration {
    if (durationSeconds > 0) return Duration(seconds: durationSeconds);
    final a = startedAt;
    final b = endedAt;
    if (a == null || b == null || !b.isAfter(a)) return null;
    return b.difference(a);
  }

  /// Boshqa odam yaqinda ([ringTimeout] ichida) boshlagan, hali tugamagan va
  /// men hali javob bermagan qo'ng'iroq (rad etgan, qo'shilgan bo'lsam — yo'q).
  bool isFreshIncomingFor(String me, DateTime now) {
    if (id.isEmpty || callerUserId == me || !isLive || endedAt != null) return false;
    final mine = statusOf(me);
    if (mine.isNotEmpty && mine != 'invited') return false;
    final at = startedAt;
    if (at == null) return false;
    final age = now.difference(at);
    return age >= const Duration(seconds: -30) && age <= ringTimeout;
  }

  /// O'zim boshlagan, [staleAfter] dan eski va ichida mendan boshqa hech kim
  /// yo'q faol qo'ng'iroq (ilova yopilib qolgandan qolgan "osilgan" qo'ng'iroq).
  bool isStaleOwnFor(String me, DateTime now) {
    if (me.isEmpty || callerUserId != me || !isLive || isOver) return false;
    final at = startedAt;
    if (at == null) return false;
    return now.difference(at) > staleAfter && !othersInCall(me);
  }

  /// `participants[]` qatori: `user_id` (yoki `user.id`, `id`) va holat.
  static ChatCallMember memberOf(Map<String, dynamic> p) => (
    userId: str(pick(p, const ['user_id']) ?? pick(dict(p['user']), const ['id']) ?? p['id']).trim(),
    status: str(p['status']).trim().toLowerCase(),
  );

  factory ChatCall.fromJson(Map<String, dynamic> d) => ChatCall(
    id: str(d['id']),
    roomId: str(d['room_id']),
    callerUserId: str(d['caller_user_id']),
    callType: str(d['call_type']),
    title: str(d['title']),
    status: str(d['status']),
    startedAt: dateOf(d['started_at']),
    endedAt: dateOf(d['ended_at']),
    livekitToken: str(d['livekit_token']),
    durationSeconds: intOf(d['duration_seconds']),
    members: mapList(d['participants'], memberOf).where((m) => m.userId.isNotEmpty).toList(),
    raw: d,
  );
}
