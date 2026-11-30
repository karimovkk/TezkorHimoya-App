import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'transcript.dart';

/// Matnga o'girish hodisalari (`/ws/users/me`, §5). Faqat ish tugaganda
/// (`ready` yoki `failed`) keladi va qayta yuborilmaydi: o'tkazib yuborilgan
/// hodisa `GET` bilan tiklanadi.
sealed class TranscriptEvent {
  const TranscriptEvent();

  static const voiceEvent = 'secure_chat.message.transcript';
  static const callEvent = 'call.recording_transcript_updated';
  static const notificationEvent = 'notification.created';

  /// Bildirishnoma hodisalari (`transcription.ready` / `transcription.failed`).
  static const readyNotice = 'transcription.ready';
  static const failedNotice = 'transcription.failed';

  /// Kadr → hodisa (boshqa kadr — null).
  static TranscriptEvent? parse(Map<String, dynamic> frame) {
    final event = str(frame['event']).trim();
    switch (event) {
      case voiceEvent:
        final d = _body(frame);
        final room = str(d['room_id']).trim();
        final message = str(d['message_id']).trim();
        if (room.isEmpty || message.isEmpty) return null;
        return VoiceTranscriptEvent(roomId: room, messageId: message, transcript: Transcript.fromJson(d));
      case callEvent:
        final d = _body(frame);
        final room = str(d['room_id']).trim();
        final call = str(d['call_id']).trim();
        if (room.isEmpty || call.isEmpty) return null;
        // Xona va qo'ng'iroq kanallariga — qisqasi (matnsiz, bo'laksiz): `GET` kerak.
        final full = d.containsKey('text') || d.containsKey('segments');
        return CallTranscriptEvent(
          roomId: room,
          callId: call,
          status: TranscriptStatus.parse(d['status']),
          transcript: full ? Transcript.fromJson(d) : null,
        );
      case notificationEvent:
        return TranscriptNotice.tryParse(frame);
    }
    return null;
  }

  /// Hodisa maydonlari: tepada, ba'zan `data` / `payload` ichida.
  static Map<String, dynamic> _body(Map<String, dynamic> frame) {
    if (frame.containsKey('room_id')) return frame;
    for (final k in const ['data', 'payload']) {
      final inner = dict(frame[k]);
      if (inner.containsKey('room_id')) return inner;
    }
    return frame;
  }
}

/// `secure_chat.message.transcript` — ovozli xabar matni tayyor yoki bo'lmadi
/// (xonaning hamma ishtirokchisiga).
final class VoiceTranscriptEvent extends TranscriptEvent {
  const VoiceTranscriptEvent({required this.roomId, required this.messageId, required this.transcript});

  final String roomId;
  final String messageId;
  final Transcript transcript;
}

/// `call.recording_transcript_updated`. So'ragan odamga — to'liq ([transcript]);
/// xona va qo'ng'iroq kanallariga — faqat holat ([transcript] null: `GET` kerak).
final class CallTranscriptEvent extends TranscriptEvent {
  const CallTranscriptEvent({required this.roomId, required this.callId, required this.status, this.transcript});

  final String roomId;
  final String callId;
  final TranscriptStatus status;
  final Transcript? transcript;
}

/// `notification.created` ichidagi `transcription.ready` / `.failed`
/// (§5 "Notifications"). Matn yo'q — faqat manba va id'lar.
final class TranscriptNotice extends TranscriptEvent {
  const TranscriptNotice({
    required this.ready,
    required this.sourceType,
    this.roomId = '',
    this.callId = '',
    this.fileId = '',
    this.jobId = '',
  });

  final bool ready;

  /// `call_recording` | `workspace_file`.
  final String sourceType;
  final String roomId;
  final String callId;
  final String fileId;
  final String jobId;

  bool get isCall => sourceType == 'call_recording';

  /// `notification.created` kadri: bildirishnoma `notification`, `data` yoki
  /// `payload` ichida; hodisa nomi va id'lar uning `data`/`meta` sida.
  static TranscriptNotice? tryParse(Map<String, dynamic> frame) {
    final payload = dict(frame['data']).isNotEmpty ? dict(frame['data']) : dict(frame['payload']);
    var n = dict(frame['notification']);
    if (n.isEmpty) n = dict(payload['notification']);
    if (n.isEmpty) n = payload.isNotEmpty ? payload : frame;
    final data = {...dict(n['meta']), ...dict(n['metadata']), ...dict(n['data'])};
    final event = str(pick(data, const ['event']) ?? pick(n, const ['event', 'event_type', 'type'])).trim();
    if (event != TranscriptEvent.readyNotice && event != TranscriptEvent.failedNotice) return null;
    String id(String key) => str(data[key] ?? n[key]).trim();
    final source = id('source_type');
    if (source.isEmpty) return null;
    return TranscriptNotice(
      ready: event == TranscriptEvent.readyNotice,
      sourceType: source,
      roomId: id('room_id'),
      callId: id('call_id'),
      fileId: id('file_id'),
      jobId: id('job_id'),
    );
  }
}
