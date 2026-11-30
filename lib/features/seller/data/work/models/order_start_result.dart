import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// `POST …/start` javobi: holat, muddat, ochilgan chat.
///
/// Web: `normOrderStart` (`marketRuntime.ts`).
class OrderStartResult {
  const OrderStartResult({
    required this.orderId,
    required this.status,
    required this.startedAt,
    required this.expectedCompletedAt,
    required this.roomId,
    required this.chatReadOnly,
  });

  final String orderId;
  final String status;
  final DateTime? startedAt;
  final DateTime? expectedCompletedAt;

  /// Xizmat chati ('' — javobda yo'q).
  final String roomId;
  final bool chatReadOnly;

  factory OrderStartResult.fromJson(Map<String, dynamic> d, {String orderId = ''}) {
    final o = dict(d['order']);
    final chat = dict(d['chat'] ?? o['chat']);
    final own = trimmed(o['id'] ?? d['order_id']);
    return OrderStartResult(
      orderId: own.isNotEmpty ? own : orderId,
      status: trimmed(d['status'] ?? o['status']).toLowerCase(),
      startedAt: dateOf(d['started_at'] ?? o['started_at']),
      expectedCompletedAt: dateOf(d['expected_completed_at'] ?? o['expected_completed_at']),
      roomId: trimmed(chat['room_id'] ?? chat['id'] ?? d['secure_chat_room_id'] ?? o['secure_chat_room_id']),
      chatReadOnly: chat['read_only'] == true,
    );
  }
}
