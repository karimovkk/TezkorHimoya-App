import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'support_attachment.dart';

/// Murojaatdagi bitta xabar.
///
/// Web: `law/lib/services/support.ts` → `normSupportMessage`. Matn
/// `content`, `payload.message`, `payload.content`, `message` yoki `text`
/// da keladi; yuboruvchi `sender_user_id` yoki `sender{id, name, role}`.
/// Rol kelmasa, murojaat egasi ([clientUserId]) bo'yicha aniqlanadi.
class SupportMessage {
  const SupportMessage({
    required this.id,
    this.ticketId = '',
    this.senderUserId = '',
    this.senderName = '',
    this.senderRole = '',
    this.messageType = 'text',
    this.content = '',
    this.attachments = const [],
    this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> j, {String ticketId = '', String clientUserId = ''}) {
    final hasPayload = j['payload'] != null;
    final p = dict(j['payload']);
    final sender = dict(j['sender']);
    final senderUserId =
        str(pickDefined(j, const ['sender_user_id']) ?? p['sender_user_id'] ?? sender['id'] ?? j['owner_user_id']);
    final messageType = str(pickDefined(j, const ['message_type']) ?? p['message_type'], 'text');
    final explicitRole = str(pickDefined(j, const ['sender_role']) ?? p['sender_role'] ?? sender['role']);
    final derivedRole = messageType == 'system'
        ? 'system'
        : clientUserId.isNotEmpty
            ? (senderUserId == clientUserId ? 'client' : 'operator')
            : '';
    final rawTitle = str(j['title']).trim();
    final text = _firstText([j['content'], p['message'], p['content'], j['message'], j['text']]);
    final senderName = str(pickDefined(j, const ['sender_name']) ?? p['sender_name']).trim();
    return SupportMessage(
      id: str(pickDefined(j, const ['id', 'message_id'])),
      ticketId: str(pickDefined(j, const ['ticket_id']) ?? p['ticket_id'], ticketId),
      senderUserId: senderUserId,
      senderName: senderName.isNotEmpty
          ? senderName
          : str(pickDefined(sender, const ['name', 'full_name', 'lawyer_name'])).trim(),
      senderRole: explicitRole.isNotEmpty ? explicitRole : derivedRole,
      messageType: messageType,
      // Matn bo'lmasa, eski yozuvlarda sarlavha xabar o'rnida bo'ladi.
      content: text.isNotEmpty
          ? text
          : (rawTitle.isNotEmpty && rawTitle != 'Support message' && !hasPayload ? rawTitle : ''),
      attachments: mapList(pickDefined(j, const ['attachments']) ?? p['attachments'], SupportAttachment.fromJson),
      createdAt: dateOf(j['created_at']),
    );
  }

  /// JS `a ?? b ?? c`: birinchi null bo'lmagan matn (bo'sh matn ham qiymat).
  /// Obyekt (masalan, yuborish javobidagi `message: {...}`) matn emas.
  static String _firstText(List<Object?> values) {
    for (final v in values) {
      if (v is String) return v;
      if (v is num) return '$v';
    }
    return '';
  }

  final String id;
  final String ticketId;
  final String senderUserId;
  final String senderName;

  /// `client` | `operator` | `system` | `ai` | `assistant` | ... (bo'sh — noma'lum).
  final String senderRole;

  /// `text` | `system` | ...
  final String messageType;
  final String content;
  final List<SupportAttachment> attachments;
  final DateTime? createdAt;

  /// AI instruktor rollari (web `AI_ROLES`).
  static const aiRoles = {'ai', 'assistant', 'ai_instructor', 'bot'};

  bool get isSystem => messageType == 'system' || senderRole == 'system';
  bool get isAi => !isSystem && aiRoles.contains(senderRole);

  /// Ko'rsatiladigan xabar (web `isVisibleMessage`): matn, fayl yoki tizim xabari.
  bool get isVisible => content.trim().isNotEmpty || attachments.isNotEmpty || messageType == 'system';

  /// Yuborish javobida kelmagan maydonlarni to'ldiradi (web `sendSupportMessage`
  /// dan keyingi `{...m, senderUserId: m.senderUserId || meId, ...}`).
  SupportMessage withFallback({required String senderUserId, required String content, required DateTime createdAt}) =>
      SupportMessage(
        id: id,
        ticketId: ticketId,
        senderUserId: this.senderUserId.isNotEmpty ? this.senderUserId : senderUserId,
        senderName: senderName,
        senderRole: senderRole,
        messageType: messageType,
        content: this.content.isNotEmpty ? this.content : content,
        attachments: attachments,
        createdAt: this.createdAt ?? createdAt,
      );
}
