import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Hujjat bo'yicha advokat bilan xavfsiz chat: `GET /document-requests/{id}/chat`.
/// Advokat ishni olmaguncha `available: false`.
///
/// Web: `getDocumentRequestChat` (`law/lib/services/backend.ts`).
class DocChatInfo {
  const DocChatInfo({
    required this.available,
    required this.roomId,
    required this.messagesUrl,
    required this.uploadUrl,
    required this.wsUrl,
  });

  final bool available;

  /// `room.id ?? room.room_id ?? room_id`.
  final String roomId;
  final String messagesUrl;
  final String uploadUrl;
  final String wsUrl;

  /// Chatni ochish mumkinmi.
  bool get canOpen => available && roomId.isNotEmpty;

  factory DocChatInfo.fromJson(Map<String, dynamic> j) {
    final room = dict(j['room']);
    return DocChatInfo(
      available: boolOf(j['available']),
      roomId: str(room['id'] ?? room['room_id'] ?? j['room_id']),
      messagesUrl: str(j['messages_url']),
      uploadUrl: str(j['upload_url']),
      wsUrl: str(j['ws_url']),
    );
  }
}
