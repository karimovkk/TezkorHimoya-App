import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Xonaning oxirgi xabari (ro'yxatdagi ko'rinish uchun).
/// Web: `normSecureRoomLastMessage` (backend.ts).
class SecureRoomLastMessage {
  const SecureRoomLastMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.messageType,
    required this.content,
    required this.isBlocked,
    required this.createdAt,
    required this.isMine,
  });

  final String id;
  final String senderId;
  final String senderName;

  /// `text` | `file` | `voice` | `system` | `meeting` | `result` | `call` (eski `reaction`).
  final String messageType;

  /// Filtrlangan matn (`filtered_content`, bo'lmasa `content`).
  final String content;
  final bool isBlocked;
  final DateTime? createdAt;
  final bool isMine;

  /// Obyekt bo'lmasa (yoki ro'yxat bo'lsa) — null.
  static SecureRoomLastMessage? fromJsonOrNull(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    return SecureRoomLastMessage(
      id: str(d['id']),
      senderId: str(pickDefined(d, const ['sender_user_id', 'sender_id', 'senderId'])),
      senderName: str(pickDefined(d, const ['sender_name', 'senderName'])),
      messageType: str(pickDefined(d, const ['message_type', 'messageType']), 'text'),
      content: str(pickDefined(d, const ['filtered_content', 'content'])),
      isBlocked: d['is_blocked'] == true || d['isBlocked'] == true,
      createdAt: dateOf(pickDefined(d, const ['created_at', 'createdAt'])),
      isMine: d['is_mine'] == true || d['isMine'] == true,
    );
  }

  SecureRoomLastMessage copyWith({bool? isMine}) => SecureRoomLastMessage(
        id: id,
        senderId: senderId,
        senderName: senderName,
        messageType: messageType,
        content: content,
        isBlocked: isBlocked,
        createdAt: createdAt,
        isMine: isMine ?? this.isMine,
      );
}
