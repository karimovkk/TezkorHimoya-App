import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Bekor qilishni ko'rib chiqish (advokat so'ragan, operator hal qiladi).
///
/// Web: `normCancellationReview`, `normCancellationChat` (`marketRuntime.ts`)
/// — advokat ekrani o'qiydigan maydonlar.
class SellerCancellationReview {
  const SellerCancellationReview({
    required this.id,
    required this.orderId,
    required this.status,
    required this.reason,
    required this.action,
    required this.groupChatRoomId,
    required this.serviceChatRoomId,
    required this.discussionRoomId,
    required this.discussionReadOnly,
    required this.createdAt,
    required this.resolvedAt,
    required this.clientVisibleReason,
  });

  final String id;
  final String orderId;
  final String status;
  final String reason;

  /// Operator qarori: `continue`, `cancel`, `reassign` va boshqalar.
  final String action;
  final String groupChatRoomId;
  final String serviceChatRoomId;

  /// Operator ochgan alohida muhokama xonasi ('' — yo'q).
  final String discussionRoomId;
  final bool discussionReadOnly;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  /// Mijoz va advokatga ko'rsatiladigan izoh (operator ichki izohi emas).
  final String clientVisibleReason;

  /// Qaror chiqqanmi (web `isReviewResolved`).
  bool get resolved => action.isNotEmpty || resolvedAt != null || RegExp('resolv|closed|done').hasMatch(status);

  factory SellerCancellationReview.fromJson(Map<String, dynamic> d) {
    final r = dict(d['review'] ?? d['cancellation_review']);
    final src = r.isNotEmpty ? r : d;
    final ctx = dict(src['context'] ?? d['context']);
    final chat = dict(src['chat'] ?? d['chat']);
    final order = dict(src['order'] ?? ctx['order'] ?? d['order']);
    final resolution = dict(src['resolution']);
    final resolutionWord = src['resolution'] is String ? (src['resolution'] as String).trim() : '';
    final actionRaw = trimmed(src['action'] ?? resolution['action'] ?? src['resolution_action']);
    // Muhokama xonasi: `cancellation_chat`, `chat.room_id` yoki alohida id.
    Object? discussionRaw = src['cancellation_chat'];
    if (discussionRaw == null) {
      if (trimmed(chat['room_id']).isNotEmpty) {
        discussionRaw = chat;
      } else {
        final roomOnly = trimmed(src['cancellation_chat_room_id'] ?? d['cancellation_chat_room_id']);
        if (roomOnly.isNotEmpty) discussionRaw = {'room_id': roomOnly};
      }
    }
    final outer = dict(discussionRaw);
    final disc = dict(outer['chat']).isNotEmpty ? dict(outer['chat']) : outer;
    final discStatus = trimmed(disc['status']).toLowerCase();
    return SellerCancellationReview(
      id: trimmed(src['id'] ?? src['review_id']),
      orderId: trimmed(src['order_id'] ?? order['id']),
      status: trimmed(src['status']).toLowerCase(),
      reason: str(src['reason']),
      action: (actionRaw.isNotEmpty ? actionRaw : resolutionWord).toLowerCase(),
      groupChatRoomId: trimmed(
        src['group_chat_room_id'] ?? d['group_chat_room_id'] ?? resolution['group_chat_room_id'],
      ),
      serviceChatRoomId: trimmed(
        src['service_chat_room_id'] ??
            src['secure_chat_room_id'] ??
            ctx['secure_chat_room_id'] ??
            order['secure_chat_room_id'] ??
            src['chat_room_id'],
      ),
      discussionRoomId: trimmed(disc['room_id'] ?? disc['secure_chat_room_id'] ?? disc['id']),
      discussionReadOnly: disc['read_only'] == true || discStatus == 'closed' || discStatus == 'read_only',
      createdAt: dateOf(src['created_at']),
      resolvedAt: dateOf(src['resolved_at']),
      clientVisibleReason: str(src['client_visible_reason'] ?? resolution['client_visible_reason']),
    );
  }
}
