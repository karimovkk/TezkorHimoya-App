import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/transcripts/transcript.dart' show TranscriptSegment;

import 'voice_lang.dart';
import 'voice_text_failure.dart';

/// Matn qayerda tayyorlandi.
enum VoiceTextSource {
  /// Telefonning o'zida (iOS 26+, internetsiz).
  device,

  /// Tezkor Himoya'da (o'zbekcha; ovozli xabar allaqachon suhbatda saqlangan).
  server,
}

/// Tayyor matn (faqat xotirada; hech qayerga yozilmaydi va yuborilmaydi).
@immutable
class VoiceTextResult {
  const VoiceTextResult({
    required this.text,
    required this.lang,
    this.confidence = -1,
    this.seconds = 0,
    this.hidden = false,
    this.source = VoiceTextSource.device,
    this.segments = const [],
  });

  /// Tayyor matn (ko'rsatish va nusxa olishda kontaktlar `•••`).
  final String text;
  final VoiceLang lang;

  /// Qayerda o'girildi ("Telefonda o'girildi" yoki "Tezkor Himoya o'girdi").
  final VoiceTextSource source;

  /// O'rtacha ishonch 0..1; -1 — noma'lum.
  final double confidence;
  final double seconds;

  /// Foydalanuvchi "Matnni yashirish"ni bosgan.
  final bool hidden;

  /// Vaqtli bo'laklar (faqat Tezkor Himoya o'girganda; bo'sh — faqat [text]).
  final List<TranscriptSegment> segments;

  /// Shundan past ishonchda "Til to'g'ri tanlanganmi?" (TTS sinovlari:
  /// to'g'ri til 0,86 / 0,98, noto'g'ri til 0,24 — haqiqiy ovozda sozlanadi).
  static const lowConfidenceBelow = 0.5;

  bool get lowConfidence => confidence >= 0 && confidence < lowConfidenceBelow;

  VoiceTextResult copyWith({bool? hidden}) => VoiceTextResult(
    text: text,
    lang: lang,
    confidence: confidence,
    seconds: seconds,
    hidden: hidden ?? this.hidden,
    source: source,
    segments: segments,
  );

  @override
  bool operator ==(Object other) =>
      other is VoiceTextResult &&
      other.text == text &&
      other.lang == lang &&
      other.confidence == confidence &&
      other.seconds == seconds &&
      other.hidden == hidden &&
      other.source == source &&
      listEquals(other.segments, segments);

  @override
  int get hashCode => Object.hash(text, lang, confidence, seconds, hidden, source, Object.hashAll(segments));
}

/// Bitta ovozli xabarning matnga o'girish holati:
/// idle → (queued) → fetching → (model) → transcribing → done | failed;
/// to'xtatilsa — idle (yoki oldingi tayyor matn).
@immutable
sealed class VoiceTextState {
  const VoiceTextState();

  /// Ish ketmoqda (yana bosilsa — e'tiborsiz; "×" bilan to'xtatiladi).
  bool get busy => false;
}

final class VoiceTextIdle extends VoiceTextState {
  const VoiceTextIdle();

  @override
  bool operator ==(Object other) => other is VoiceTextIdle;

  @override
  int get hashCode => 0;
}

/// Oldingi xabar o'girilyapti — navbatda.
final class VoiceTextQueued extends VoiceTextState {
  const VoiceTextQueued(this.lang);

  final VoiceLang lang;

  @override
  bool get busy => true;

  @override
  bool operator ==(Object other) => other is VoiceTextQueued && other.lang == lang;

  @override
  int get hashCode => Object.hash('q', lang);
}

/// Ovozli xabar yuklanmoqda (Bearer bilan, faqat ilova orqali).
final class VoiceTextFetching extends VoiceTextState {
  const VoiceTextFetching(this.lang);

  final VoiceLang lang;

  @override
  bool get busy => true;

  @override
  bool operator ==(Object other) => other is VoiceTextFetching && other.lang == lang;

  @override
  int get hashCode => Object.hash('f', lang);
}

/// Apple til modeli yuklanmoqda (bir marta; ovoz yuborilmaydi).
final class VoiceTextModel extends VoiceTextState {
  const VoiceTextModel(this.lang, this.fraction);

  final VoiceLang lang;
  final double? fraction;

  @override
  bool get busy => true;

  @override
  bool operator ==(Object other) => other is VoiceTextModel && other.lang == lang && other.fraction == fraction;

  @override
  int get hashCode => Object.hash('m', lang, fraction);
}

/// Telefon matnga o'giryapti; [partial] — tayyor bo'laklar.
final class VoiceTextRunning extends VoiceTextState {
  const VoiceTextRunning(this.lang, {this.partial = '', this.fraction});

  final VoiceLang lang;
  final String partial;
  final double? fraction;

  @override
  bool get busy => true;

  @override
  bool operator ==(Object other) =>
      other is VoiceTextRunning && other.lang == lang && other.partial == partial && other.fraction == fraction;

  @override
  int get hashCode => Object.hash('r', lang, partial, fraction);
}

/// Tezkor Himoya ishni navbatga qo'ydi (202) yoki u allaqachon ketmoqda
/// (409): matn realtime hodisa yoki `GET` bilan keladi. [queued] — hali
/// navbatda (aks holda — o'girilmoqda).
final class VoiceTextServerWait extends VoiceTextState {
  const VoiceTextServerWait(this.lang, {this.queued = false});

  final VoiceLang lang;
  final bool queued;

  @override
  bool get busy => true;

  @override
  bool operator ==(Object other) => other is VoiceTextServerWait && other.lang == lang && other.queued == queued;

  @override
  int get hashCode => Object.hash('w', lang, queued);
}

final class VoiceTextDone extends VoiceTextState {
  const VoiceTextDone(this.result);

  final VoiceTextResult result;

  @override
  bool operator ==(Object other) => other is VoiceTextDone && other.result == result;

  @override
  int get hashCode => result.hashCode;
}

/// Bo'lmadi: [failure] va (yuklab olishda) asl xato — matni `errorText` dan.
/// [retryAt] — [VoiceTextFailure.rateLimited] da: shu paytgacha "Qayta
/// urinish" nofaol.
final class VoiceTextFailed extends VoiceTextState {
  const VoiceTextFailed(this.failure, this.lang, {this.error, this.retryAt});

  final VoiceTextFailure failure;
  final VoiceLang lang;
  final Object? error;
  final DateTime? retryAt;

  @override
  bool operator ==(Object other) =>
      other is VoiceTextFailed &&
      other.failure == failure &&
      other.lang == lang &&
      other.error == error &&
      other.retryAt == retryAt;

  @override
  int get hashCode => Object.hash(failure, lang, error, retryAt);
}
