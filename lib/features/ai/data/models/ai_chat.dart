import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// AI chatlar tarixidagi bitta suhbat.
///
/// Web manbasi: `law/lib/api.ts` (`normChat`).
class AiChat {
  const AiChat({required this.id, required this.title, this.lastMessage, this.updatedAt});

  final String id;

  /// Bo'sh bo'lishi mumkin — ekranda "Yangi chat" ko'rsatiladi.
  final String title;

  /// Oxirgi xabar (Markdown).
  final String? lastMessage;
  final DateTime? updatedAt;

  factory AiChat.fromJson(Object? v) {
    final d = dict(v);
    final last = d['last_message'] ?? d['lastMessage'];
    final lastText = last is String ? last : str(dict(last)['content']);
    return AiChat(
      id: str(pickDefined(d, const ['id', 'chat_id'])),
      title: str(d['title']),
      lastMessage: lastText.isEmpty ? null : lastText,
      updatedAt: d['updated_at'] is String ? dateOf(d['updated_at']) : null,
    );
  }

  /// Javob ro'yxat yoki `chats` / `items` / `data` ichida keladi.
  static List<AiChat> listFromBody(Object? body) =>
      listFrom(body, const ['chats', 'items', 'data']).map(AiChat.fromJson).toList();

  AiChat copyWith({String? title, String? lastMessage, DateTime? updatedAt}) => AiChat(
        id: id,
        title: title ?? this.title,
        lastMessage: lastMessage ?? this.lastMessage,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
