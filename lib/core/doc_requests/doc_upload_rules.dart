import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'picked_doc_file.dart';

/// Yuklash cheklovlari (`GET /platform/policies` → `workspace`; web
/// `normPolicies`): fayl hajmi `file_max_mb` (standart 50 MB) va ruxsat
/// etilgan turlar — ilova ro'yxati ([baseExtensions]) bilan siyosatdagi
/// `allowed_extensions` ning kesishmasi, `blocked_extensions` siz.
@immutable
class DocUploadPolicy {
  const DocUploadPolicy({this.maxMb = defaultMaxMb, this.extensions = baseExtensions});

  static const defaultMaxMb = 50;

  /// Ilova yuboradigan turlar (PDF, Word, rasm).
  static const baseExtensions = ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'webp'];

  static const defaults = DocUploadPolicy();

  final int maxMb;

  /// Ruxsat etilgan kengaytmalar (kichik harflar, nuqtasiz).
  final List<String> extensions;

  int get maxBytes => maxMb * 1024 * 1024;

  /// Siyosat javobi (`{items|sections: {workspace: …}}` yoki to'g'ridan-to'g'ri).
  /// O'qib bo'lmasa — standart qoidalar.
  factory DocUploadPolicy.fromJson(Object? body) {
    final d = dict(body);
    final items = d['items'] is Map ? dict(d['items']) : (d['sections'] is Map ? dict(d['sections']) : d);
    final w = dict(items['workspace']);
    if (w.isEmpty) return defaults;
    final mb = intOf(w['file_max_mb'], 0);
    String norm(Object? e) => str(e).trim().toLowerCase().replaceFirst(RegExp(r'^\.'), '');
    final allowed = strList(w['allowed_extensions']).map(norm).where((e) => e.isNotEmpty).toSet();
    final blocked = strList(w['blocked_extensions']).map(norm).toSet();
    final ext = [
      for (final e in baseExtensions)
        if ((allowed.isEmpty || allowed.contains(e)) && !blocked.contains(e)) e,
    ];
    // Kesishma bo'sh bo'lsa (g'alati sozlama) — ilova ro'yxati: backend o'zi 415 bilan rad etadi.
    return DocUploadPolicy(
      maxMb: mb > 0 ? mb.clamp(1, 2048) : defaultMaxMb,
      extensions: ext.isEmpty ? baseExtensions : ext,
    );
  }

  /// Tanlangan faylning muammosi (null — yuborsa bo'ladi).
  DocPickProblem? check(PickedDocFile f) {
    if (!extensions.contains(f.ext)) return DocPickProblem.type;
    if (f.size <= 0) return DocPickProblem.empty;
    if (f.size > maxBytes) return DocPickProblem.tooBig;
    return null;
  }
}

/// Faylni yuborishdan oldin topilgan muammo.
enum DocPickProblem { type, tooBig, empty }
