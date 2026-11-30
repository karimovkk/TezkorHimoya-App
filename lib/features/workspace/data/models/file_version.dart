import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Fayl versiyasi: `GET /workspace/files/{id}/versions` elementi.
///
/// Web: `normVersion` (`law/lib/services/backend.ts`; web'da UI yo'q).
@immutable
class FileVersion {
  const FileVersion({
    required this.id,
    this.version = 0,
    this.fileName = '',
    this.fileUrl = '',
    this.downloadUrl = '',
    this.note = '',
    this.createdAt,
  });

  final String id;

  /// Tartib raqami (0 — backend bermagan).
  final int version;
  final String fileName;
  final String fileUrl;
  final String downloadUrl;
  final String note;
  final DateTime? createdAt;

  factory FileVersion.fromJson(Map<String, dynamic> j) => FileVersion(
    id: str(j['id']).trim(),
    version: intOf(pick(j, const ['version', 'version_number', 'number'])),
    fileName: str(pick(j, const ['file_name', 'filename'])).trim(),
    fileUrl: str(j['file_url']).trim(),
    downloadUrl: str(j['download_url']).trim(),
    note: str(pick(j, const ['note', 'comment'])).trim(),
    createdAt: dateOf(pick(j, const ['created_at', 'updated_at'])),
  );

  /// Ro'yxat javobi (`items`, `data`, `versions` yoki to'g'ridan-to'g'ri):
  /// yangisi tepada (raqam, bo'lmasa sana bo'yicha).
  static List<FileVersion> listFromBody(Object? body) {
    final list = [
      for (final m in listFrom(body, const ['items', 'data', 'versions']).whereType<Map>())
        FileVersion.fromJson(dict(m)),
    ]..removeWhere((v) => v.id.isEmpty);
    list.sort((a, b) {
      if (a.version != b.version) return b.version.compareTo(a.version);
      final at = a.createdAt, bt = b.createdAt;
      if (at == null || bt == null) return 0;
      return bt.compareTo(at);
    });
    return list;
  }
}
