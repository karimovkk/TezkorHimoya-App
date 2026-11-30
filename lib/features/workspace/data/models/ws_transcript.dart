import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Matnga o'girish holati (`status`): so'ralmagan → navbatda → o'girilmoqda
/// → tayyor yoki xato. Noma'lum qiymat — [notRequested].
enum WsSttStatus {
  notRequested,
  queued,
  processing,
  ready,
  failed;

  static WsSttStatus parse(Object? v) => switch (str(v).trim().toLowerCase()) {
    'queued' || 'pending' => queued,
    'processing' || 'running' || 'in_progress' => processing,
    'ready' || 'done' || 'completed' => ready,
    'failed' || 'error' => failed,
    _ => notRequested,
  };

  /// Navbatda yoki o'girilmoqda (kuzatish kerak).
  bool get active => this == queued || this == processing;

  /// Yakunlangan (tayyor yoki xato) — mahalliy yozuv o'chiriladi.
  bool get done => this == ready || this == failed;

  /// Hayot siklidagi tartib (bir xil ish uchun qaysi holat keyinroq).
  int get stage => switch (this) {
    notRequested => 0,
    queued => 1,
    processing => 2,
    ready || failed => 3,
  };
}

/// Yozuv tili (`language`): avtomatik (standart), o'zbekcha, ruscha. Backend
/// boshqa qiymatni 422 bilan rad etadi.
enum WsSttLanguage {
  auto,
  uz,
  ru;

  String get code => name;

  static WsSttLanguage parse(Object? v) => switch (str(v).trim().toLowerCase()) {
    'uz' || 'uz_latn' || 'uz_cyrl' => uz,
    'ru' => ru,
    _ => auto,
  };
}

/// Matnning bir bo'lagi (soniyalarda).
@immutable
class WsSttSegment {
  const WsSttSegment({required this.start, required this.end, required this.text});

  final double start;
  final double end;
  final String text;

  static List<WsSttSegment> listOfJson(Object? v) => [
    for (final m in listOf(v).whereType<Map>())
      if (str(dict(m)['text']).trim().isNotEmpty)
        WsSttSegment(
          start: numOf(dict(m)['start']).toDouble().clamp(0, double.maxFinite).toDouble(),
          end: numOf(dict(m)['end']).toDouble().clamp(0, double.maxFinite).toDouble(),
          text: str(dict(m)['text']).trim(),
        ),
  ];

  @override
  bool operator ==(Object other) =>
      other is WsSttSegment && other.start == start && other.end == end && other.text == text;

  @override
  int get hashCode => Object.hash(start, end, text);
}

/// Ish faylining matni (MOBILE STT 2026-11-23 §4.1–4.4): `POST
/// /workspace/files/transcribe` elementi, `GET /workspace/files/{id}/transcript`
/// javobi, `WorkspaceFileOut.transcript` va `workspace.file_transcript_updated`
/// hodisasi — hammasi bir shaklda.
///
/// Matn log qilinmaydi ([toString] da yo'q).
@immutable
class WsTranscript {
  const WsTranscript({
    this.fileId = '',
    this.fileName = '',
    this.status = WsSttStatus.notRequested,
    this.text = '',
    this.lang = '',
    this.confidence,
    this.durationSeconds,
    this.segments = const [],
    this.jobId = '',
    this.errorCode = '',
    this.language = WsSttLanguage.auto,
    this.requestedAt,
    this.completedAt,
    this.retryAfter,
  });

  final String fileId;
  final String fileName;
  final WsSttStatus status;

  /// To'liq matn ('' — hali yo'q yoki nutq topilmadi).
  final String text;

  /// Matn tili: `uz_latn`, `ru` ('' — noma'lum).
  final String lang;

  /// Tilni aniqlash ishonchi (0..1; null — yo'q).
  final double? confidence;
  final double? durationSeconds;
  final List<WsSttSegment> segments;
  final String jobId;

  /// Xato kodi (`stt_audio_unreadable`, `file_storage_missing` …; '' — yo'q).
  final String errorCode;

  /// So'ralgan til (qayta urinishda shu yuboriladi).
  final WsSttLanguage language;
  final DateTime? requestedAt;
  final DateTime? completedAt;

  /// Qayta so'rash oralig'i (soniya; navbatda va o'girilayotganda 5).
  final int? retryAfter;

  bool get active => status.active;
  bool get ready => status == WsSttStatus.ready;
  bool get failed => status == WsSttStatus.failed;

  /// Tayyor, lekin nutq topilmadi.
  bool get noSpeech => ready && text.trim().isEmpty && segments.isEmpty;

  /// Matn: `text`, bo'lmasa bo'laklardan.
  String get fullText {
    final t = text.trim();
    if (t.isNotEmpty || segments.isEmpty) return t;
    return segments.map((s) => s.text).join(' ');
  }

  Duration? get duration {
    final d = durationSeconds;
    if (d != null && d > 0) return Duration(milliseconds: (d * 1000).round());
    if (segments.isNotEmpty && segments.last.end > 0) return Duration(milliseconds: (segments.last.end * 1000).round());
    return null;
  }

  factory WsTranscript.fromJson(Object? body, {String fileId = ''}) {
    final j = dict(body);
    final retry = intOrNull(j['retry_after']);
    final conf = numOrNull(j['confidence'])?.toDouble();
    final dur = numOrNull(j['duration_seconds'])?.toDouble();
    return WsTranscript(
      fileId: str(pick(j, const ['file_id', 'source_id']) ?? fileId).trim(),
      fileName: str(j['file_name']).trim(),
      status: WsSttStatus.parse(j['status']),
      text: str(j['text']),
      lang: str(j['lang']).trim().toLowerCase(),
      confidence: conf == null || conf < 0 ? null : conf,
      durationSeconds: dur == null || dur <= 0 ? null : dur,
      segments: WsSttSegment.listOfJson(j['segments']),
      jobId: str(j['job_id']).trim(),
      errorCode: str(j['error_code']).trim(),
      language: WsSttLanguage.parse(j['language']),
      requestedAt: dateOf(j['requested_at']),
      completedAt: dateOf(j['completed_at']),
      retryAfter: retry == null || retry <= 0 ? null : retry,
    );
  }

  /// Fayl modelidagi `transcript`: null yoki bo'sh — so'ralmagan (null).
  static WsTranscript? maybe(Object? v, {String fileId = ''}) {
    if (v is! Map || v.isEmpty) return null;
    return WsTranscript.fromJson(v, fileId: fileId);
  }

  /// Qaysi biri yangiroq: [local] (POST, GET, hodisa) yoki [remote] (fayllar
  /// daraxtidagi nusxa). Bir xil ish — keyingi bosqich; turli ish — vaqti
  /// keyinrog'i; bilib bo'lmasa — [local] (u odatda yangiroq).
  static WsTranscript? newer(WsTranscript? local, WsTranscript? remote) {
    if (local == null) return remote;
    if (remote == null) return local;
    if (local.status == WsSttStatus.notRequested) return remote;
    if (remote.status == WsSttStatus.notRequested) return local;
    if (local.jobId.isNotEmpty && local.jobId == remote.jobId) {
      return remote.status.stage > local.status.stage ? remote : local;
    }
    final a = local.completedAt ?? local.requestedAt;
    final b = remote.completedAt ?? remote.requestedAt;
    if (a != null && b != null && b.isAfter(a)) return remote;
    return local;
  }

  WsTranscript copyWith({String? fileId, String? fileName, WsSttLanguage? language}) => WsTranscript(
    fileId: fileId ?? this.fileId,
    fileName: fileName ?? this.fileName,
    status: status,
    text: text,
    lang: lang,
    confidence: confidence,
    durationSeconds: durationSeconds,
    segments: segments,
    jobId: jobId,
    errorCode: errorCode,
    language: language ?? this.language,
    requestedAt: requestedAt,
    completedAt: completedAt,
    retryAfter: retryAfter,
  );

  @override
  bool operator ==(Object other) =>
      other is WsTranscript &&
      other.fileId == fileId &&
      other.fileName == fileName &&
      other.status == status &&
      other.text == text &&
      other.lang == lang &&
      other.confidence == confidence &&
      other.durationSeconds == durationSeconds &&
      listEquals(other.segments, segments) &&
      other.jobId == jobId &&
      other.errorCode == errorCode &&
      other.language == language &&
      other.requestedAt == requestedAt &&
      other.completedAt == completedAt &&
      other.retryAfter == retryAfter;

  @override
  int get hashCode => Object.hash(fileId, status, jobId, errorCode, text.length, segments.length, completedAt);

  /// Matn hech qayerga chiqmasin (log, xato matni).
  @override
  String toString() => 'WsTranscript($fileId, ${status.name}, ${text.length} chars, job $jobId)';
}

/// `POST /workspace/files/transcribe` javobi (202): elementlar va yangi
/// navbatga qo'yilganlar soni.
@immutable
class WsTranscribeResult {
  const WsTranscribeResult({this.items = const [], this.queued = 0});

  final List<WsTranscript> items;
  final int queued;

  factory WsTranscribeResult.fromJson(Object? body, {WsSttLanguage language = WsSttLanguage.auto}) {
    final j = dict(body);
    final items = [
      for (final m in listFrom(body, const ['items', 'data', 'files']).whereType<Map>())
        _withLanguage(WsTranscript.fromJson(m), dict(m), language),
    ];
    return WsTranscribeResult(
      items: [
        for (final t in items)
          if (t.fileId.isNotEmpty) t,
      ],
      queued: intOf(j['queued'], items.where((t) => t.active).length),
    );
  }

  /// Javobda `language` bo'lmasa — so'ralgani (qayta urinishda kerak).
  static WsTranscript _withLanguage(WsTranscript t, Map<String, dynamic> j, WsSttLanguage language) =>
      j['language'] == null ? t.copyWith(language: language) : t;
}
