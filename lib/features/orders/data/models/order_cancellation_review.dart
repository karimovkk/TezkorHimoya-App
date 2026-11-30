import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/orders/data/order_text.dart';

/// Bekor qilish so'rovi (call-markaz ko'rib chiqadi).
///
/// Web: `normCancellationReview` (`law/lib/services/marketRuntime.ts`) —
/// mijoz ekrani uchun kerakli maydonlar.
class OrderCancellationReview {
  const OrderCancellationReview({
    required this.id,
    required this.orderId,
    required this.status,
    required this.reason,
    required this.action,
    required this.note,
    required this.groupChatRoomId,
    required this.serviceChatRoomId,
    required this.discussionRoomId,
    required this.discussionReadOnly,
    required this.requesterRole,
    required this.clientVisibleReason,
    required this.createdAt,
    required this.resolvedAt,
  });

  final String id;
  final String orderId;
  final String status;
  final String reason;

  /// Qaror: `continue`, `new_terms` (shartlar yangilandi), `cancel` (operator yopgani ham), `reassign`.
  final String action;
  final String note;
  final String groupChatRoomId;
  final String serviceChatRoomId;

  /// Call-markaz ochgan alohida muhokama xonasi (`cancellation_chat`,
  /// `chat.room_id` yoki `cancellation_chat_room_id`); '' — yo'q.
  final String discussionRoomId;

  /// Muhokama yopilgan: tarixni o'qish mumkin, yozib bo'lmaydi.
  final bool discussionReadOnly;

  /// Kim so'radi: `client`, `seller`, ...
  final String requesterRole;
  final String clientVisibleReason;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  /// Qaror chiqqanmi.
  bool get isResolved => action.isNotEmpty || resolvedAt != null || RegExp('resolv|closed|done').hasMatch(status);

  /// Mijozga ochiladigan muhokama xonasi ('' — yo'q): muhokama, bo'lmasa eski
  /// `group_chat_room_id`; buyurtmaning xizmat chati hech qachon emas.
  ///
  /// Web: `CancellationRequest` (`groupRoomId`).
  String discussionRoomFor(String orderRoomId) {
    final raw = discussionRoomId.isNotEmpty ? discussionRoomId : groupChatRoomId;
    return raw.isNotEmpty && raw != orderRoomId && raw != serviceChatRoomId ? raw : '';
  }

  /// [room] — yopilgan muhokama (faqat tarix).
  bool discussionClosedFor(String room) => discussionReadOnly && room.isNotEmpty && room == discussionRoomId;

  /// Web: `normCancellationChat` — xona `room_id`/`secure_chat_room_id`/`id`
  /// (ichma-ich `chat` ham), `read_only` yoki `status` closed/read_only.
  static ({String roomId, bool readOnly})? _discussionOf(Object? v) {
    final outer = dict(v);
    final inner = dict(outer['chat']);
    final c = inner.isNotEmpty ? inner : outer;
    final roomId = str(c['room_id'] ?? c['secure_chat_room_id'] ?? c['id']).trim();
    if (roomId.isEmpty) return null;
    final status = str(c['status']).trim().toLowerCase();
    return (roomId: roomId, readOnly: c['read_only'] == true || status == 'closed' || status == 'read_only');
  }

  /// Backend qaror so'zi → ilova so'zi.
  static String _actionOf(String raw) => switch (raw) {
    'new_price' => 'new_terms',
    'refund' => 'cancel',
    _ => raw,
  };

  factory OrderCancellationReview.fromJson(Map<String, dynamic> d) {
    final r = dict(d['review'] ?? d['cancellation_review']);
    final src = r.isNotEmpty ? r : d;
    final ctx = dict(src['context'] ?? d['context']);
    final order = dict(src['order'] ?? ctx['order'] ?? d['order']);
    final resolution = dict(src['resolution']);
    final resolutionWord = src['resolution'] is String ? (src['resolution'] as String).trim() : '';
    final action = str(src['action'] ?? resolution['action'] ?? src['resolution_action']).trim();
    // Muhokama: `cancellation_chat`, bo'lmasa `chat` (room_id bilan), bo'lmasa
    // `cancellation_chat_room_id`.
    final chat = dict(src['chat'] ?? d['chat']);
    final legacyRoom = src['cancellation_chat_room_id'] ?? d['cancellation_chat_room_id'];
    final discussion = _discussionOf(
      src['cancellation_chat'] ??
          (strOrNull(chat['room_id']) != null
              ? chat
              : (strOrNull(legacyRoom) != null ? {'room_id': legacyRoom} : null)),
    );
    return OrderCancellationReview(
      id: str(src['id'] ?? src['review_id']).trim(),
      orderId: str(src['order_id'] ?? order['id']).trim(),
      status: str(src['status']).trim().toLowerCase(),
      reason: str(src['reason']),
      action: _actionOf((action.isNotEmpty ? action : resolutionWord).toLowerCase()),
      note: str(src['note'] ?? resolution['note'] ?? src['resolution_note']),
      groupChatRoomId: str(src['group_chat_room_id'] ?? d['group_chat_room_id'] ?? resolution['group_chat_room_id'])
          .trim(),
      serviceChatRoomId: str(
        src['service_chat_room_id'] ??
            src['secure_chat_room_id'] ??
            ctx['secure_chat_room_id'] ??
            order['secure_chat_room_id'] ??
            src['chat_room_id'],
      ).trim(),
      discussionRoomId: discussion?.roomId ?? '',
      discussionReadOnly: discussion?.readOnly ?? false,
      requesterRole: str(src['requester_role'] ?? dict(src['requester'])['role']).trim().toLowerCase(),
      clientVisibleReason: withoutSettlement(str(src['client_visible_reason'] ?? resolution['client_visible_reason'])),
      createdAt: dateOf(src['created_at']),
      resolvedAt: dateOf(src['resolved_at']),
    );
  }
}
