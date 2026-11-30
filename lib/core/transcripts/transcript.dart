import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Matnga o'girish holati (backend STT, 2026-11-23, §4.1):
/// `not_requested` → `queued` → `processing` → `ready` | `failed`.
enum TranscriptStatus {
  notRequested,
  queued,
  processing,
  ready,
  failed;

  /// Javobdagi `status`; noma'lum qiymat — [notRequested].
  static TranscriptStatus parse(Object? raw) => switch (str(raw).trim().toLowerCase()) {
    'queued' => queued,
    'processing' => processing,
    'ready' => ready,
    'failed' => failed,
    _ => notRequested,
  };

  /// Ish ketmoqda (navbatda yoki o'girilmoqda).
  bool get active => this == queued || this == processing;
}

/// Bitta bo'lak: [start]–[end] soniyalari va matni.
@immutable
class TranscriptSegment {
  const TranscriptSegment({required this.start, required this.end, required this.text});

  final double start;
  final double end;
  final String text;

  /// `{start, end, text}`; matnsiz bo'lak — null.
  static TranscriptSegment? tryParse(Object? raw) {
    final d = dict(raw);
    final text = str(d['text']).trim();
    if (text.isEmpty) return null;
    final start = numOf(d['start']).toDouble();
    final end = numOf(d['end']).toDouble();
    return TranscriptSegment(start: start < 0 ? 0 : start, end: end < start ? start : end, text: text);
  }

  @override
  bool operator ==(Object other) =>
      other is TranscriptSegment && other.start == start && other.end == end && other.text == text;

  @override
  int get hashCode => Object.hash(start, end, text);
}

/// Tezkor Himoya tayyorlagan matn (ovozli xabar, qo'ng'iroq yozuvi yoki
/// fayl): `POST`/`GET …/transcript` javobi va realtime hodisalar shakli.
///
/// Matn faqat xotirada turadi. U logga ham, xotiraga ham yozilmaydi
/// ([toString] matnsiz).
@immutable
class Transcript {
  const Transcript({
    this.status = TranscriptStatus.notRequested,
    this.text = '',
    this.lang = '',
    this.confidence,
    this.durationSeconds,
    this.segments = const [],
    this.jobId = '',
    this.errorCode = '',
    this.completedAt,
    this.retryAfter,
  });

  /// Hali so'ralmagan.
  static const none = Transcript();

  final TranscriptStatus status;

  /// Matn ('' — hali tayyor emas yoki nutq topilmadi). Kontaktlar
  /// backendning o'zida yashirilgan bo'lishi mumkin — matn o'zgartirilmaydi.
  final String text;

  /// Tayyor matn yozuvi: `uz_latn`, `uz_cyrl`, `ru` ('' — noma'lum).
  final String lang;

  /// Tilni aniqlash ishonchi 0..1 (null — aytilmagan).
  final double? confidence;
  final double? durationSeconds;

  /// Vaqtli bo'laklar (bo'sh — faqat [text]).
  final List<TranscriptSegment> segments;
  final String jobId;

  /// `failed` sababi (`stt_audio_unreadable` …; '' — yo'q).
  final String errorCode;
  final DateTime? completedAt;

  /// Ish ketayotganda — necha soniyadan keyin qayta so'rash (odatda 5).
  final int? retryAfter;

  bool get ready => status == TranscriptStatus.ready;
  bool get failed => status == TranscriptStatus.failed;
  bool get active => status.active;

  /// Tayyor, lekin nutq topilmadi.
  bool get noSpeech => ready && text.trim().isEmpty;

  /// Javob yoki hodisadan. Matn bo'lib holat aytilmagan bo'lsa — `ready`.
  /// Fayl javobida (`WorkspaceFileOut`) obyekt `transcript` ichida keladi.
  factory Transcript.fromJson(Object? body) {
    var d = dict(body);
    final nested = d['transcript'];
    if (nested is Map && !d.containsKey('status')) d = dict(nested);
    final text = str(d['text']);
    var status = TranscriptStatus.parse(d['status']);
    if (status == TranscriptStatus.notRequested && str(d['status']).trim().isEmpty && text.trim().isNotEmpty) {
      status = TranscriptStatus.ready;
    }
    final conf = numOrNull(d['confidence'])?.toDouble();
    final duration = numOrNull(d['duration_seconds'])?.toDouble();
    final retry = intOrNull(d['retry_after']);
    return Transcript(
      status: status,
      text: text.trim(),
      lang: str(d['lang']).trim().toLowerCase(),
      confidence: conf == null || conf.isNaN ? null : conf.clamp(0, 1).toDouble(),
      durationSeconds: duration == null || duration < 0 ? null : duration,
      segments: [for (final s in listOf(d['segments'])) ?TranscriptSegment.tryParse(s)],
      jobId: str(d['job_id']).trim(),
      errorCode: str(d['error_code']).trim(),
      completedAt: dateOf(d['completed_at']),
      retryAfter: retry == null || retry <= 0 ? null : retry,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Transcript &&
      other.status == status &&
      other.text == text &&
      other.lang == lang &&
      other.confidence == confidence &&
      other.durationSeconds == durationSeconds &&
      listEquals(other.segments, segments) &&
      other.jobId == jobId &&
      other.errorCode == errorCode &&
      other.completedAt == completedAt &&
      other.retryAfter == retryAfter;

  @override
  int get hashCode => Object.hash(
    status,
    text,
    lang,
    confidence,
    durationSeconds,
    Object.hashAll(segments),
    jobId,
    errorCode,
    completedAt,
    retryAfter,
  );

  /// Matn hech qayerga chiqmasin (log, xato matni).
  @override
  String toString() => 'Transcript(${status.name}, ${text.length} chars, $lang, ${segments.length} segments)';
}

/// `failed` sababi (§4.7) — foydalanuvchiga ko'rsatiladigan guruh. Hammasi
/// qayta urinsa bo'ladi: yangi `POST` yangi ish ochadi.
enum TranscriptFailure {
  /// `stt_audio_unreadable`: fayl buzilgan yoki formati mos emas.
  unreadable,

  /// `stt_audio_too_long`: 4 soatdan uzun.
  tooLong,

  /// `stt_media_not_found`, `file_storage_missing`: fayl endi yo'q.
  missing,

  /// `stt_stale`: ish vaqt chegarasiga yetdi.
  stale,

  /// `stt_busy`: navbat butun kutish davomida to'la bo'ldi.
  busy,

  /// `stt_unavailable`, `stt_invalid_response`, `stt_failed` va boshqa `stt_*`.
  failed;

  static TranscriptFailure of(String errorCode) => switch (errorCode.trim().toLowerCase()) {
    'stt_audio_unreadable' => unreadable,
    'stt_audio_too_long' => tooLong,
    'stt_media_not_found' || 'file_storage_missing' => missing,
    'stt_stale' => stale,
    'stt_busy' => busy,
    _ => failed,
  };
}
