/// Matnga o'girish nima uchun bo'lmadi. Kodlar — native kanal xato kodlari
/// (`FlutterError.code`, `ios/Runner/VoiceTextBridge.swift`); [download] va
/// [unavailable] — faqat Dart tomonida. [notParticipant] dan boshlab —
/// matnni Tezkor Himoya'dan olishdagi xatolar
/// (`POST /secure-chats/{room}/messages/{id}/transcript`, backend STT
/// 2026-11-23, §4.6–4.7); kodlari — backendniki.
enum VoiceTextFailure {
  /// Bu tilni telefon tanimaydi (bugun — o'zbekcha).
  unsupportedLanguage('unsupported_language'),

  /// Telefonda shu til diktovkasi o'rnatilmagan (iOS 15–18 yo'li).
  needsSetup('needs_setup'),

  /// Til modelini yuklab bo'lmadi (odatda internet yo'q).
  modelDownload('model_download'),

  /// Ovoz faylini o'qib bo'lmadi.
  format('format'),

  /// Nutq topilmadi.
  empty('empty'),

  /// Juda uzun (15 daqiqadan ortiq).
  tooLong('too_long'),

  /// Nutqni tanishga ruxsat berilmagan.
  permission('permission'),

  /// Telefonda diktovka o'chirilgan.
  dictationOff('dictation_off'),

  /// Telefon band (resurs yetmadi) yoki navbat to'la.
  busy('busy'),

  /// Foydalanuvchi to'xtatdi (yoki ilova fonda uzoq qoldi).
  cancelled('cancelled'),

  /// Boshqa xato.
  failed('failed'),

  /// Native qism yo'q yoki javob bermadi.
  unavailable('unavailable'),

  /// Ovozli xabarni yuklab bo'lmadi yoki internet yo'q (matn — `errorText`).
  download('download'),

  /// 403 `not_participant`: men bu suhbat ishtirokchisi emasman (qayta urinish yo'q).
  notParticipant('not_participant'),

  /// 429 `transcription_rate_limit`: so'rovlar ko'p — `Retry-After` soniyadan
  /// keyin qayta urinish mumkin ([VoiceTextFailed.retryAt]).
  rateLimited('transcription_rate_limit'),

  /// 503 `stt_unavailable`: o'girish xizmati vaqtincha ishlamayapti.
  sttUnavailable('stt_unavailable'),

  /// `stt_audio_unreadable`: yozuv buzilgan yoki formati mos emas.
  sttUnreadable('stt_audio_unreadable'),

  /// `stt_audio_too_long`: yozuv 4 soatdan uzun.
  sttTooLong('stt_audio_too_long'),

  /// `stt_media_not_found`, `file_storage_missing`: yozuv endi yo'q.
  sttMissing('stt_media_not_found'),

  /// `stt_stale`: o'girish juda uzoq davom etdi.
  sttStale('stt_stale'),

  /// `stt_busy`: xizmat band.
  sttBusy('stt_busy'),

  /// 413 `voice_too_long`: ovozli xabar 5 daqiqadan (10 MB dan) uzun.
  voiceTooLong('voice_too_long'),

  /// 404 (`voice_message_not_found`, `voice_file_not_found`, `room_not_found`).
  notFound('voice_message_not_found'),

  /// 422 `unsupported_language`: Tezkor Himoya bu tilni o'girmaydi.
  langRejected('lang_rejected');

  const VoiceTextFailure(this.code);

  final String code;

  /// Native kodidan; tanilmasa — [failed].
  static VoiceTextFailure fromCode(String? code) {
    for (final f in values) {
      if (f.code == code) return f;
    }
    return failed;
  }
}

/// Native yoki tayyorlash bosqichidagi xato.
class VoiceTextException implements Exception {
  const VoiceTextException(this.failure);

  final VoiceTextFailure failure;

  @override
  String toString() => 'VoiceTextException(${failure.code})';
}
