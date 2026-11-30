import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'secure_file.dart';
import 'secure_reply.dart';
import 'secure_sender.dart';

/// Maxfiy chat xabari: tarix (`GET .../messages`), REST javobi va xona
/// socketidagi kadr bir xil o'qiladi. Web: `normSecureMsgCore` +
/// `normSecureMsgFile` (backend.ts).
class SecureMessage {
  const SecureMessage({
    required this.id,
    required this.senderId,
    required this.content,
    this.isBlocked = false,
    this.blockReason = '',
    this.createdAt,
    this.messageType = 'text',
    this.file,
    this.sender,
    this.replyToId = '',
    this.replyTo,
    this.meta = const {},
    this.isDeleted = false,
    this.editedAt,
    this.canEdit = false,
    this.canDeleteForEveryone = false,
    this.reactions = const [],
  });

  final String id;
  final String senderId;

  /// Filtrlangan matn (`filtered_content`, bo'lmasa `content`). Xodimlar uchun
  /// `[metadata_only]` bo'lishi mumkin.
  final String content;
  final bool isBlocked;

  /// Server matni (o'zbekcha) — `localizeServerText` bilan ko'rsatiladi.
  final String blockReason;
  final DateTime? createdAt;

  /// `text` | `file` | `voice` | `system` | `meeting` | `result` | `call`.
  final String messageType;
  final SecureFile? file;
  final SecureSender? sender;

  /// Javob berilgan xabar id'si (`reply_to_message_id` yoki `meta` ichida).
  final String replyToId;
  final SecureReply? replyTo;

  /// Xom `meta` (masalan `result` xabaridagi `urgent_advokat_request_id`).
  final Map<String, dynamic> meta;

  /// MD 2026-11-26 §12: hamma uchun o'chirilgan (o'rnida "Xabar o'chirildi"), tahrirlangan vaqti va
  /// server ruxsatlari (tugmalar shundan; server o'zi ham tekshiradi).
  final bool isDeleted;
  final DateTime? editedAt;
  final bool canEdit;
  final bool canDeleteForEveryone;

  /// §13: `[{emoji, count, mine}]`.
  final List<MessageReaction> reactions;

  factory SecureMessage.fromJson(Map<String, dynamic> d) {
    final meta = dict(d['meta']);
    final r = d['reply_to'] is Map ? dict(d['reply_to']) : null;
    return SecureMessage(
      id: str(d['id']),
      senderId: str(pickDefined(d, const ['sender_user_id', 'sender_id', 'senderId'])),
      content: str(pickDefined(d, const ['filtered_content', 'content'])),
      isBlocked: boolOf(d['is_blocked']),
      blockReason: str(d['block_reason']),
      createdAt: dateOf(pickDefined(d, const ['created_at', 'createdAt'])),
      messageType: strOrNull(d['message_type']) ?? 'text',
      file: SecureFile.fromMeta(meta),
      sender: SecureSender.fromJsonOrNull(d['sender']),
      replyToId: str(d['reply_to_message_id'] ?? meta['reply_to_message_id']),
      replyTo: r == null ? null : SecureReply.fromJson(r),
      meta: meta,
      isDeleted: boolOf(d['is_deleted']),
      editedAt: dateOf(d['edited_at']),
      canEdit: boolOf(d['can_edit']),
      canDeleteForEveryone: boolOf(d['can_delete_for_everyone']),
      reactions: [for (final x in listOf(d['reactions'])) ?MessageReaction.fromJsonOrNull(dict(x))],
    );
  }

  SecureMessage copyWith({
    String? content,
    bool? isDeleted,
    DateTime? editedAt,
    bool? canEdit,
    bool? canDeleteForEveryone,
    List<MessageReaction>? reactions,
  }) => SecureMessage(
    id: id,
    senderId: senderId,
    content: content ?? this.content,
    isBlocked: isBlocked,
    blockReason: blockReason,
    createdAt: createdAt,
    messageType: messageType,
    file: (isDeleted ?? this.isDeleted) ? null : file,
    sender: sender,
    replyToId: replyToId,
    replyTo: replyTo,
    meta: meta,
    isDeleted: isDeleted ?? this.isDeleted,
    editedAt: editedAt ?? this.editedAt,
    canEdit: canEdit ?? this.canEdit,
    canDeleteForEveryone: canDeleteForEveryone ?? this.canDeleteForEveryone,
    reactions: reactions ?? this.reactions,
  );

  /// Shu xabarning iqtibos ko'rinishi (javob yozilayotganda).
  SecureReply asReply() =>
      SecureReply(id: id, sender: sender, messageType: messageType, content: content, isBlocked: isBlocked);
}

/// Xabar reaksiyasi (MD 2026-11-26 §13): emoji, nechta va o'zimniki-mi.
class MessageReaction {
  const MessageReaction({required this.emoji, required this.count, this.mine = false});

  final String emoji;
  final int count;
  final bool mine;

  static MessageReaction? fromJsonOrNull(Map<String, dynamic> d) {
    final emoji = str(d['emoji']).trim();
    final count = intOf(d['count'], 0);
    if (emoji.isEmpty || count <= 0) return null;
    return MessageReaction(emoji: emoji, count: count, mine: boolOf(d['mine']));
  }
}
