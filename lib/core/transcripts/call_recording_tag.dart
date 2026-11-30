import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Qo'ng'iroq yozuvi haqida qisqa ma'lumot (`CallSessionOut`, backend
/// 2026-11-23): yozuv turi (`recording_mode`: `server` — Tezkor Himoya'dagi
/// nusxa, `local_audio` — faqat telefonda), holati (`recording_status`:
/// `off`, `requested`, `approved`, `denied`, `recording`, `consent_denied`,
/// `processing`, `stopped`, `ready`) va yuklab olish havolasi bormi.
///
/// Matnga o'girish faqat Tezkor Himoya'dagi yozuvdan va yozuv to'xtagach
/// ([transcribable]); telefondagi yozuvni "Fayllar" orqali o'girish mumkin.
@immutable
class CallRecordingTag {
  const CallRecordingTag({this.mode = '', this.status = '', this.hasDownload = false});

  static const none = CallRecordingTag();

  /// `server` | `local_audio` ('' — aytilmagan).
  final String mode;
  final String status;

  /// `recording_download_url` bor (nusxa Tezkor Himoya'da).
  final bool hasDownload;

  static const _recorded = {'recording', 'processing', 'stopped', 'ready'};
  static const _over = {'processing', 'stopped', 'ready'};

  /// Tezkor Himoya'dagi nusxa: turi `server` yoki (turi aytilmagan) havolasi bor.
  bool get serverCopy => mode == 'server' || (mode.isEmpty && hasDownload);

  /// Yozib olingan (hozir yoki avval).
  bool get recorded => _recorded.contains(status) || hasDownload;

  /// Yozuv to'xtagan.
  bool get stopped => _over.contains(status) || (hasDownload && status != 'recording');

  /// Matnga o'girish taklif qilinadi: Tezkor Himoya'dagi yozuv va u to'xtagan.
  /// [callOver] — qo'ng'iroq tugagan (yozuv holati yangilanmay qolgan bo'lsa ham).
  bool transcribable({bool callOver = false}) => serverCopy && (stopped || (callOver && recorded));

  /// `CallSessionOut` (yoki hodisadagi `call`) dan; tepadagi kalitlar ham
  /// qaraladi. Ma'lumot yo'q — [base] o'zgarmaydi.
  static CallRecordingTag merge(CallRecordingTag base, Map<String, dynamic> d) {
    final mode = str(d['recording_mode']).trim().toLowerCase();
    final status = str(d['recording_status']).trim().toLowerCase();
    final url = str(d['recording_download_url']).trim();
    if (mode.isEmpty && status.isEmpty && url.isEmpty) return base;
    return CallRecordingTag(
      mode: mode.isNotEmpty ? mode : base.mode,
      status: status.isNotEmpty ? status : base.status,
      hasDownload: url.isNotEmpty || base.hasDownload,
    );
  }

  factory CallRecordingTag.fromJson(Map<String, dynamic> d) => merge(none, d);

  @override
  bool operator ==(Object other) =>
      other is CallRecordingTag && other.mode == mode && other.status == status && other.hasDownload == hasDownload;

  @override
  int get hashCode => Object.hash(mode, status, hasDownload);
}
