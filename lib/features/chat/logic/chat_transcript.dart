import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart' show VoiceTextServer;

import '../data/models/secure_message.dart';
import 'chat_entry.dart';

/// Ovozli xabar → matn (Tezkor Himoya'da) — chat uchun kalit.
abstract final class ChatTranscript {
  /// YOQILGAN (backend STT 2026-11-23, §4.6): o'zbekcha (lotin va kirill)
  /// hamda ruscha matnni Tezkor Himoya tayyorlaydi — Android va iOS 26 dan
  /// eski telefonlarda ham. Javob shakli va xatolar hujjatlangan.
  static const enabled = true;
}

/// [ChatTranscript.enabled] (testlarda almashtiriladi).
final chatTranscriptEnabledProvider = Provider<bool>((ref) => ChatTranscript.enabled);

/// Ovozli xabarlarning Tezkor Himoya'dagi matni (testlarda — soxtasi).
final chatTranscriberProvider = Provider<ChatTranscriber>((ref) => ChatTranscriber(ref.read(transcriptApiProvider)));

/// Tezkor Himoya'dagi matn: faqat backenddagi ovozli xabarlar uchun (ID bor,
/// yuborilmoqda emas, `message_type: voice`). So'rovda faqat xona, xabar ID
/// va til ketadi; matn log qilinmaydi.
class ChatTranscriber {
  ChatTranscriber(this._api);

  final TranscriptApi _api;

  /// Panel uchun ([VoiceTextServer]): xabar mos bo'lmasa — null.
  VoiceTextServer? serverFor(String roomId, MessageEntry entry) {
    if (!eligible(entry)) return null;
    final id = entry.message.id;
    return VoiceTextServer(
      roomId: roomId,
      messageId: id,
      request: (lang) => _api.requestVoice(roomId, id, lang: lang.serverCode),
      fetch: () => _api.fetchVoice(roomId, id),
    );
  }

  /// Backenddagi ovozli xabar: ID bor, mahalliy/yuborilmoqda/yuborilmagan emas.
  static bool eligible(MessageEntry entry) {
    final SecureMessage m = entry.message;
    return m.messageType == 'voice' && m.id.isNotEmpty && !entry.isLocal && !entry.isPending && !entry.isFailed;
  }
}
