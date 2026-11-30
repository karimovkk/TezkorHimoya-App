import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'secure_sender.dart';

/// Javob berilgan xabarning qisqa nusxasi (`reply_to`). Faqat bir daraja:
/// iqtibosning o'z iqtibosi bo'lmaydi.
class SecureReply {
  const SecureReply({
    required this.id,
    required this.sender,
    required this.messageType,
    required this.content,
    required this.isBlocked,
  });

  final String id;
  final SecureSender? sender;
  final String messageType;
  final String content;
  final bool isBlocked;

  factory SecureReply.fromJson(Map<String, dynamic> r) => SecureReply(
        id: str(r['id']),
        sender: SecureSender.fromJsonOrNull(r['sender']),
        messageType: strOrNull(r['message_type']) ?? 'text',
        content: str(pickDefined(r, const ['filtered_content', 'content'])),
        isBlocked: boolOf(r['is_blocked']),
      );
}
