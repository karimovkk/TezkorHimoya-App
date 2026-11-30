import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Chat xonasi tegishli bo'lgan Tezkor advokat yozuvi (yozuvning
/// `secure_chat_room_id` si = xona id'si). Chat uchun kerakli qismi: ish
/// raqami, xizmat, holat (ish tugaganmi), ishtirokchilar, baholash oynasi.
///
/// Web: `normUrgentRequest`, `normPerson`, `normRating` (backend.ts),
/// `pickRecord` (messenger/rooms.ts), `urgentFinished` va
/// `countParticipants` (SecureChat.tsx). Ro'yxat, tafsilot va yaratish
/// javoblari bitta shaklda: maydon top-level'da, bo'lmasa `payload` ichida.
class ChatUrgentRecord {
  const ChatUrgentRecord({
    required this.id,
    this.workId = '',
    this.serviceKind = '',
    this.serviceTitle = '',
    this.status = '',
    this.roomId = '',
    this.finalStatuses = const [],
    this.createdAt,
    this.clientUserId = '',
    this.operatorUserId = '',
    this.claimedByUserId = '',
    this.assignedLawyerUserId = '',
    this.groupLawyerUserIds = const [],
    this.ratingAvailable = false,
    this.ratingSubmitted = false,
  });

  final String id;

  /// Mijoz va advokat bir-biriga aytadigan raqam (`LGT-20260928-C3A5DD71`).
  final String workId;

  /// `express_video_consultation`, `chat_consultation`, ...
  final String serviceKind;

  /// Server nomi (`title` | `service_title`) — tur tarjimasi bo'lmasa.
  final String serviceTitle;

  /// `open_pool` | `claimed` | `scheduled` | `in_progress` | `meeting_active` |
  /// `completed` | `cancelled` | `expired`.
  final String status;

  /// Xona: `secure_chat_room_id` | `room_id`.
  final String roomId;

  /// `lifecycle.final_statuses` (ro'yxat javoblarida bo'lmasligi mumkin).
  final List<String> finalStatuses;
  final DateTime? createdAt;
  final String clientUserId;
  final String operatorUserId;
  final String claimedByUserId;
  final String assignedLawyerUserId;
  final List<String> groupLawyerUserIds;

  /// Baholash oynasi: `rating{available, submitted}` yoki tekis
  /// `rating_available` / `rating_submitted`.
  final bool ratingAvailable;
  final bool ratingSubmitted;

  /// Ish tugaganmi (`urgentFinished`): holat yakuniylardan biri; `lifecycle`
  /// kelmagan bo'lsa — `completed`. Tugagan ishning chatiga yozilmaydi.
  bool get isFinished {
    if (status.isEmpty) return false;
    return finalStatuses.isNotEmpty ? finalStatuses.contains(status) : status == 'completed';
  }

  /// Bir xonadagi yozuvlarni tanlash uchun (`pickRecord`): bekor qilingan ham "tugagan".
  bool get _done => finalStatuses.isNotEmpty ? finalStatuses.contains(status) : status == 'completed' || status == 'cancelled';

  /// Mijoz hozir baholay oladimi — faqat backend aytgani bo'yicha, qurilma soati emas.
  bool get ratingOpen => ratingAvailable && !ratingSubmitted;

  /// Ishtirokchilar soni (`countParticipants`): mijoz, operator, olgan va
  /// biriktirilgan advokat, guruh — takrorsiz.
  int get participantCount =>
      ({clientUserId, operatorUserId, claimedByUserId, assignedLawyerUserId, ...groupLawyerUserIds}..remove('')).length;

  factory ChatUrgentRecord.fromJson(Map<String, dynamic> d) {
    final p = dict(d['payload']);
    // Top-level qiymat ustun, bo'lmasa `payload` dagisi (web `pick`).
    Object? pk(String k) => d[k] ?? p[k];
    final lc = dict(d['lifecycle']);
    final groupIds = strList(p['group_lawyer_user_ids'] ?? p['lawyer_user_ids']);
    final group = listOf(d['group_lawyers']).map(_personId).where((id) => id.isNotEmpty).toList();
    final (available, submitted) = _rating(d['rating'], d);
    return ChatUrgentRecord(
      id: str(pk('id') ?? pk('record_id')),
      workId: str(pk('work_id')),
      serviceKind: str(pk('service_kind')),
      serviceTitle: str(pk('title') ?? pk('service_title')),
      status: str(pk('status')),
      roomId: str(pk('secure_chat_room_id') ?? pk('room_id')),
      finalStatuses: strList(lc['final_statuses']),
      createdAt: dateOf(pk('created_at')),
      clientUserId: _or(_personId(d['client']), pk('client_user_id')),
      operatorUserId: _or(_personId(d['operator']), pk('operator_user_id')),
      claimedByUserId: _or(_personId(d['claimed_by']), pk('claimed_by_user_id')),
      assignedLawyerUserId: _or(_personId(d['assigned_lawyer']), pk('assigned_lawyer_user_id')),
      groupLawyerUserIds: groupIds.isNotEmpty ? groupIds : group,
      ratingAvailable: available,
      ratingSubmitted: submitted,
    );
  }

  /// Bitta xonada bir nechta yozuv bo'lishi mumkin: tugamagani ustun, keyin
  /// eng yangisi (`pickRecord`). Vaqti noma'lum bo'lsa — birinchisi qoladi.
  static ChatUrgentRecord pick(ChatUrgentRecord? a, ChatUrgentRecord b) {
    if (a == null) return b;
    if (a._done != b._done) return a._done ? b : a;
    final ta = a.createdAt;
    final tb = b.createdAt;
    return ta != null && tb != null && tb.isAfter(ta) ? b : a;
  }

  /// Xona id'si → shu xonaning yozuvi (xonasiz yozuvlar tashlanadi).
  static Map<String, ChatUrgentRecord> byRoom(Iterable<ChatUrgentRecord> records) {
    final out = <String, ChatUrgentRecord>{};
    for (final r in records) {
      if (r.roomId.isEmpty) continue;
      out[r.roomId] = pick(out[r.roomId], r);
    }
    return out;
  }

  /// `normPerson`: `id` | `user_id` ('' — shaxs yo'q).
  static String _personId(Object? v) {
    final d = dict(v);
    return str(d['id'] ?? d['user_id']);
  }

  static String _or(String first, Object? fallback) => first.isNotEmpty ? first : str(fallback);

  /// `normRating`: ichki `rating{...}` obyekt bo'lsa undan, aks holda tekis kalitlardan.
  static (bool available, bool submitted) _rating(Object? nested, Map<String, dynamic> flat) {
    final n = dict(nested);
    final has = n.containsKey('deadline_at') || n.containsKey('available') || n.containsKey('submitted');
    if (has) return (boolOf(n['available']), boolOf(n['submitted']));
    return (boolOf(flat['rating_available']), boolOf(flat['rating_submitted']));
  }
}
