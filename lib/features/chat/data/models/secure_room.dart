import 'dart:math';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'secure_participant.dart';
import 'secure_room_last_message.dart';

/// Maxfiy chat xonasi: `GET /secure-chats` qatori. Xona sarlavhasi, holati va
/// `read_only` shu qatordan olinadi (`GET /secure-chats/{id}` faqat zaxira).
///
/// Web: `normSecureRoom` / `mergeSecureRoom` (backend.ts).
class SecureRoom {
  const SecureRoom({
    required this.id,
    this.status = '',
    this.participants = const [],
    this.participantCount = 0,
    this.orderId,
    this.caseId,
    this.clientUserId,
    this.sellerUserId,
    this.createdAt,
    this.updatedAt,
    this.lastMessageAt,
    this.lastMessage,
    this.unreadCount = 0,
    this.hasUnread = false,
    this.lastReadAt,
    this.readOnly = false,
    this.kind,
    this.title,
    this.autoDeleteHours,
    this.me,
  });

  final String id;

  /// `active` | `completed` | `closed` (backend so'zi).
  final String status;

  /// Ba'zi muhitlarda bo'lmasligi mumkin — unda `clientUserId`/`sellerUserId`.
  final List<SecureParticipant> participants;
  final int participantCount;
  final String? orderId;
  final String? caseId;
  final String? clientUserId;
  final String? sellerUserId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMessageAt;
  final SecureRoomLastMessage? lastMessage;
  final int unreadCount;
  final bool hasUnread;
  final DateTime? lastReadAt;

  /// Backend yopgan (pul qaytarildi, yakuniy bekor qilish, almashtirish):
  /// tarix o'qiladi, yangi xabar, fayl va qo'ng'iroq yo'q.
  final bool readOnly;

  /// `room_type` | `kind` | `purpose` | `chat_type` (kichik harflarda).
  final String? kind;
  final String? title;

  /// Xabarlarni avtomatik o'chirish muddati, soat (0 — o'chiq; null — xona
  /// javobida yo'q). `auto_delete_hours` yoki `settings.auto_delete_hours`;
  /// o'zgartirish — `PATCH .../settings`.
  final int? autoDeleteHours;

  /// Shu foydalanuvchining shaxsiy sozlamalari (MD 2026-11-26 §10); null — backend yubormadi.
  final RoomMeSettings? me;

  /// Pastki menyu belgisi uchun: `unread_count`, faqat `has_unread` bo'lsa 1.
  int get unreadBadge => unreadCount > 0 ? unreadCount : (hasUnread ? 1 : 0);

  /// Bekor qilish muhokamasi xonasi.
  bool get isCancellationDiscussion => (kind ?? '').contains('cancellation');

  /// `completed` yoki `closed` — yangi xabar qabul qilinmaydi.
  bool get isClosedStatus {
    final s = status.trim().toLowerCase();
    return s == 'completed' || s == 'closed';
  }

  /// Ro'yxat tartibi uchun vaqt: oxirgi xabar, keyin xona vaqtlari.
  DateTime? get stamp => lastMessage?.createdAt ?? lastMessageAt ?? updatedAt ?? createdAt;

  factory SecureRoom.fromJson(Map<String, dynamic> d) {
    final lastMessage = SecureRoomLastMessage.fromJsonOrNull(pickDefined(d, const ['last_message', 'lastMessage']));
    final createdAt = dateOf(pickDefined(d, const ['created_at', 'createdAt']));
    final lastMessageAt = dateOf(pickDefined(d, const ['last_message_at', 'lastMessageAt'])) ?? lastMessage?.createdAt;
    final unread = max(0, intOf(pickDefined(d, const ['unread_count', 'unreadCount'])));
    final participants = SecureParticipant.listFrom(d['participants']);
    final kind = str(pickDefined(d, const ['room_type', 'kind', 'purpose', 'chat_type'])).toLowerCase();
    return SecureRoom(
      id: str(d['id']),
      status: str(d['status']),
      participants: participants,
      participantCount: max(
        participants.length,
        intOf(pickDefined(d, const ['participant_count', 'participantCount'])),
      ),
      orderId: strOrNull(d['order_id']),
      caseId: strOrNull(d['case_id']),
      clientUserId: strOrNull(d['client_user_id']),
      sellerUserId: strOrNull(d['seller_user_id']),
      createdAt: createdAt,
      updatedAt: dateOf(pickDefined(d, const ['updated_at', 'updatedAt'])) ?? lastMessageAt ?? createdAt,
      lastMessageAt: lastMessageAt,
      lastMessage: lastMessage,
      unreadCount: unread,
      hasUnread: d['has_unread'] == true || d['hasUnread'] == true || unread > 0,
      lastReadAt: dateOf(pickDefined(d, const ['last_read_at', 'lastReadAt'])),
      readOnly: d['read_only'] == true || d['is_read_only'] == true,
      kind: kind.isEmpty ? null : kind,
      title: strOrNull(d['title']),
      autoDeleteHours: autoDeleteOf(d),
      me: RoomMeSettings.fromJsonOrNull(d),
    );
  }

  /// `auto_delete_hours` (yoki `settings` ichida). Manfiy, son bo'lmagan yoki
  /// yo'q — null.
  static int? autoDeleteOf(Map<String, dynamic> d) {
    final settings = d['settings'] is Map ? dict(d['settings']) : const <String, dynamic>{};
    final raw =
        pickDefined(d, const ['auto_delete_hours', 'autoDeleteHours']) ??
        pickDefined(settings, const ['auto_delete_hours', 'autoDeleteHours']);
    if (raw == null) return null;
    if (raw is num) return raw < 0 ? null : raw.round();
    final n = int.tryParse(raw.toString().trim());
    return n == null || n < 0 ? null : n;
  }

  /// Socketdan kelgan qisman yangilanishni qo'shadi: faqat [d] da BOR
  /// maydonlar o'zgaradi (`mergeSecureRoom`).
  SecureRoom merge(Map<String, dynamic> d) {
    final patch = SecureRoom.fromJson(d);
    bool has(List<String> keys) => keys.any(d.containsKey);
    final hasLastMessage = has(const ['last_message', 'lastMessage']);
    final hasUnreadCount = has(const ['unread_count', 'unreadCount']);
    final last = hasLastMessage ? patch.lastMessage : lastMessage;
    final unread = hasUnreadCount ? patch.unreadCount : unreadCount;
    return SecureRoom(
      id: patch.id.isNotEmpty ? patch.id : id,
      status: patch.status.isNotEmpty ? patch.status : status,
      participants: patch.participants.isNotEmpty ? patch.participants : participants,
      participantCount: patch.participantCount != 0 ? patch.participantCount : participantCount,
      orderId: patch.orderId ?? orderId,
      caseId: patch.caseId ?? caseId,
      clientUserId: patch.clientUserId ?? clientUserId,
      sellerUserId: patch.sellerUserId ?? sellerUserId,
      createdAt: patch.createdAt ?? createdAt,
      updatedAt: has(const ['updated_at', 'updatedAt']) ? (patch.updatedAt ?? updatedAt) : updatedAt,
      lastMessageAt: has(const ['last_message_at', 'lastMessageAt'])
          ? (patch.lastMessageAt ?? lastMessageAt)
          : (hasLastMessage && last?.createdAt != null ? last!.createdAt : lastMessageAt),
      lastMessage: last,
      unreadCount: unread,
      hasUnread: has(const ['has_unread', 'hasUnread']) ? patch.hasUnread : (hasUnreadCount ? unread > 0 : hasUnread),
      lastReadAt: has(const ['last_read_at', 'lastReadAt']) ? patch.lastReadAt : lastReadAt,
      readOnly: patch.readOnly || readOnly,
      kind: patch.kind ?? kind,
      title: patch.title ?? title,
      autoDeleteHours: patch.autoDeleteHours ?? autoDeleteHours,
      me: patch.me ?? me,
    );
  }

  SecureRoom copyWith({
    int? unreadCount,
    bool? hasUnread,
    bool? readOnly,
    SecureRoomLastMessage? lastMessage,
    int? autoDeleteHours,
  }) => SecureRoom(
    id: id,
    status: status,
    participants: participants,
    participantCount: participantCount,
    orderId: orderId,
    caseId: caseId,
    clientUserId: clientUserId,
    sellerUserId: sellerUserId,
    createdAt: createdAt,
    updatedAt: updatedAt,
    lastMessageAt: lastMessageAt,
    lastMessage: lastMessage ?? this.lastMessage,
    unreadCount: unreadCount ?? this.unreadCount,
    hasUnread: hasUnread ?? this.hasUnread,
    lastReadAt: lastReadAt,
    readOnly: readOnly ?? this.readOnly,
    kind: kind,
    title: title,
    autoDeleteHours: autoDeleteHours ?? this.autoDeleteHours,
    me: me,
  );
}

/// Xonaning shaxsiy sozlamalari: ovozsiz (tugash vaqti; uzoq kelajak — doim), qadash va tartibi, arxiv.
/// Faqat shu foydalanuvchiga, uning hamma qurilmalarida (`PATCH /secure-chats/{id}/me-settings`).
class RoomMeSettings {
  const RoomMeSettings({this.mutedUntil, this.pinned = false, this.pinOrder = 0, this.archived = false});

  final DateTime? mutedUntil;
  final bool pinned;
  final int pinOrder;
  final bool archived;

  /// Xona javobida (yoki `me_settings`/`settings` ichida) shaxsiy maydonlar bo'lsa; yo'q — null.
  static RoomMeSettings? fromJsonOrNull(Map<String, dynamic> d) {
    final nested = [d['me_settings'], d['my_settings']].whereType<Map>().map(dict).firstOrNull;
    final src = nested ?? d;
    const keys = ['muted_until', 'pinned', 'pin_order', 'archived'];
    if (!keys.any(src.containsKey)) return null;
    return RoomMeSettings(
      mutedUntil: dateOf(src['muted_until'])?.toLocal(),
      pinned: src['pinned'] == true,
      pinOrder: intOf(src['pin_order'], 0),
      archived: src['archived'] == true,
    );
  }
}
