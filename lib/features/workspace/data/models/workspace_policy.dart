import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Yuklangan faylning muammosi (yuborishdan oldin topiladi). [caf] — iPhone'ning
/// CAF yozuvi (backend 415 bilan rad etadi; M4A yoki WAV qilib saqlash kerak).
enum WorkspacePickProblem { type, tooBig, empty, caf }

/// Ish fayllarini yuklash qoidalari: `GET /platform/policies` → `workspace`
/// (web `normPolicies`): `file_max_mb` (standart 50), `video_max_mb`
/// (standart 200), `allowed_extensions`, `blocked_extensions`.
///
/// Ruxsat ro'yxati kelmasa — ilovaning standart ro'yxati ([defaultExtensions]);
/// taqiqlanganlari ([defaultBlocked] va backend ro'yxati) hech qachon
/// yuklanmaydi. Backend baribir o'zi ham tekshiradi (415/413).
///
/// Audio va video (MOBILE STT 2026-11-23 §3): [mediaExtensions] backend
/// ro'yxatiga qo'shiladi (taqiqlanmagan bo'lsa); `.oga` — `.ogg` nomi bilan
/// yuklanadi, `.caf` — tushunarli sabab bilan rad etiladi ([pickerExtensions]
/// ikkalasini ham tanlashga beradi). Hajm: audio — [fileMaxMb], `.mp4`/`.mov`
/// — [videoMaxMb].
@immutable
class WorkspacePolicy {
  const WorkspacePolicy({
    this.fileMaxMb = defaultFileMaxMb,
    this.videoMaxMb = defaultVideoMaxMb,
    this.extensions = defaultExtensions,
    this.blocked = defaultBlocked,
  });

  static const defaultFileMaxMb = 50;
  static const defaultVideoMaxMb = 100;

  /// Bitta fayl uchun server chegarasi — 100 MiB, video ham (MD 2026-11-26 §15; 1 GB — umumiy xotira).
  static const serverMaxMb = 100;

  /// Advokat ish fayllari uchun odatiy turlar: hujjatlar, jadvallar, taqdimot,
  /// rasm, audio, video va arxiv.
  static const defaultExtensions = [
    'pdf', 'doc', 'docx', 'rtf', 'odt', 'txt', //
    'xls', 'xlsx', 'ods', 'csv', 'ppt', 'pptx', //
    'jpg', 'jpeg', 'png', 'webp', 'heic', 'gif', //
    ...mediaExtensions,
    'zip', 'rar', '7z',
  ];

  /// Telefon yozadigan audio va video (backend ruxsat ro'yxati, MOBILE STT §3).
  static const mediaExtensions = [
    'mp3', 'm4a', 'ogg', 'opus', 'wav', 'webm', 'mp4', 'mov', 'aac', 'amr', '3gp', 'flac', //
  ];

  /// Hech qachon yuklanmaydigan (bajariladigan) turlar.
  static const defaultBlocked = [
    'exe',
    'apk',
    'bat',
    'cmd',
    'com',
    'msi',
    'scr',
    'sh',
    'js',
    'jar',
    'vbs',
    'ps1',
    'dll',
  ];

  /// [videoMaxMb] chegarasidagi turlar (backend: faqat `.mp4` va `.mov`).
  static const videoExtensions = {'mp4', 'mov'};

  static const defaults = WorkspacePolicy();

  final int fileMaxMb;
  final int videoMaxMb;

  /// Ruxsat etilgan kengaytmalar (kichik harflar, nuqtasiz).
  final List<String> extensions;

  /// Taqiqlangan kengaytmalar.
  final List<String> blocked;

  /// Siyosat javobi (`{items|sections: {workspace: …}}` yoki to'g'ridan-to'g'ri).
  /// O'qib bo'lmasa — standart qoidalar.
  factory WorkspacePolicy.fromJson(Object? body) {
    final d = dict(body);
    final items = d['items'] is Map ? dict(d['items']) : (d['sections'] is Map ? dict(d['sections']) : d);
    final w = dict(items['workspace']);
    if (w.isEmpty) return defaults;
    String norm(Object? e) => str(e).trim().toLowerCase().replaceFirst(RegExp(r'^\.+'), '');
    final blocked = {...defaultBlocked, ...strList(w['blocked_extensions']).map(norm).where((e) => e.isNotEmpty)};
    final listed = strList(w['allowed_extensions']).map(norm).where((e) => e.isNotEmpty).toList();
    final allowed = [
      for (final e in {...listed, if (listed.isNotEmpty) ...mediaExtensions})
        if (!blocked.contains(e)) e,
    ];
    final file = intOf(w['file_max_mb']);
    final video = intOf(w['video_max_mb']);
    return WorkspacePolicy(
      fileMaxMb: file > 0 ? file.clamp(1, serverMaxMb) : defaultFileMaxMb,
      videoMaxMb: video > 0 ? video.clamp(1, serverMaxMb) : defaultVideoMaxMb,
      extensions: allowed.isEmpty
          ? [
              for (final e in defaultExtensions)
                if (!blocked.contains(e)) e,
            ]
          : allowed,
      blocked: blocked.toList(),
    );
  }

  /// [ext] uchun eng katta hajm (MB): video — [videoMaxMb], qolgani — [fileMaxMb].
  int maxMbFor(String ext) => videoExtensions.contains(ext) ? videoMaxMb : fileMaxMb;

  /// Fayl tanlagichga beriladigan turlar: ruxsat etilganlar, `.oga` (`.ogg`
  /// nomi bilan yuklanadi) va `.caf` (tanlansa — sababi aytiladi).
  List<String> get pickerExtensions => [
    ...extensions,
    if (extensions.contains('ogg') && !extensions.contains('oga')) 'oga',
    if (!extensions.contains('caf') && !blocked.contains('caf')) 'caf',
  ];

  /// Fayl muammosi (null — yuklasa bo'ladi).
  WorkspacePickProblem? check({required String ext, required int size}) {
    final e = ext.toLowerCase();
    if (e == 'caf' && !extensions.contains('caf')) return WorkspacePickProblem.caf;
    if (e.isEmpty || blocked.contains(e) || !extensions.contains(e)) return WorkspacePickProblem.type;
    if (size <= 0) return WorkspacePickProblem.empty;
    if (size > maxMbFor(e) * 1024 * 1024) return WorkspacePickProblem.tooBig;
    return null;
  }
}
