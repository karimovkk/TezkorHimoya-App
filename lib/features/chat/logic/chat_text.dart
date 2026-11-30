import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';

import '../data/models/hidden_notice.dart';
import '../data/models/secure_message.dart';

export '../data/models/hidden_notice.dart';

/// Chat matnlari bo'yicha sof yordamchilar (web `lib/chatFilter.ts`,
/// `SecureChat.tsx`).

/// Kontent ochish ruxsati yo'q xodim uchun server shu matnni beradi.
const metadataOnly = '[metadata_only]';

/// Eski mijozlar munosabatni (emoji) alohida xabar sifatida saqlagan.
/// Bunday yozuv xabar emas: ko'rsatilmaydi, sanalmaydi.
const legacyReactionType = 'reaction';

bool isLegacyReaction(String messageType) => messageType == legacyReactionType;

/// Tasmada ko'rsatilmaydigan xabar: eski munosabat yoki [isHiddenNotice].
bool isSkippedMessage(SecureMessage m) => isLegacyReaction(m.messageType) || isHiddenNotice(m.messageType, m.content);

/// Xona haqidagi xabarlar (pufakcha emas, markazdagi izoh).
const noticeMessageTypes = {'system', 'result'};

/// Ro'yxatdagi oxirgi xabarda rasm nomi.
final imageNamePattern = RegExp(r'\.(jpe?g|png|webp|gif|heic|heif|avif)$', caseSensitive: false);

final _machineName = RegExp(
  r'^(?:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|[0-9a-f]{16,}|\d{10,})$',
  caseSensitive: false,
);
final _machinePrefixed = RegExp(r'^(?:voice|file|image|photo)[-_]\d{8,}$', caseSensitive: false);

/// Kamera/tizim bergan ma'nosiz nom (`96B3381C-....heic`, `voice-1730000000000.m4a`).
bool isMachineFileName(String name) {
  final base = name.replaceFirst(RegExp(r'\.[^.]+$'), '').trim();
  if (base.isEmpty) return true;
  return _machineName.hasMatch(base) || _machinePrefixed.hasMatch(base);
}

/// Qo'ng'iroq havolasi bormi (Zoom yoki ilova ichidagi `/secure-chats/.../join`).
bool hasCallLink(String text) => callLinkPattern.hasMatch(text);

/// Pufakchadagi matn: ovozli xabarda yo'q, fayl nomini takrorlasa yo'q.
String bodyTextOf(SecureMessage m) {
  final text = m.content;
  if (text.isEmpty || m.messageType == 'voice') return '';
  return text.trim() == (m.file?.fileName ?? '').trim() ? '' : text;
}

/// Fayl hajmi: `512 B`, `34 KB`, `2.5 MB`.
String formatFileSize(int bytes) {
  const kb = 1024;
  if (bytes <= 0) return '';
  if (bytes < kb) return '$bytes B';
  if (bytes < kb * kb) return '${(bytes / kb).round()} KB';
  return '${(bytes / (kb * kb)).toStringAsFixed(1)} MB';
}
