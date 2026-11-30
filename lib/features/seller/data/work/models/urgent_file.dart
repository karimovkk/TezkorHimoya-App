import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Tezkor advokat so'rovidagi fayl yoki ovozli xabar.
///
/// Web: `normUrgentAttachment` (`law/lib/services/backend.ts`).
class UrgentFile {
  const UrgentFile({required this.id, required this.name, required this.url, required this.durationSeconds});

  final String id;
  final String name;

  /// Yuklab olish havolasi (faqat backend domenida bo'lsa Bearer bilan).
  final String url;
  final num durationSeconds;

  /// Matn (havola) yoki obyekt; nomsiz va havolasiz bo'lsa null.
  static UrgentFile? tryParse(Object? v) {
    if (v is String) {
      if (v.isEmpty) return null;
      return UrgentFile(id: '', name: v.split('/').last.isNotEmpty ? v.split('/').last : v, url: v, durationSeconds: 0);
    }
    final d = dict(v);
    final url = str(d['url'] ?? d['file_url'] ?? d['download_url'] ?? d['path']);
    final ownName = str(d['name'] ?? d['file_name'] ?? d['filename'] ?? d['title']);
    final name = ownName.isNotEmpty ? ownName : (url.isNotEmpty ? url.split('/').last : '');
    if (url.isEmpty && name.isEmpty) return null;
    return UrgentFile(
      id: str(d['id']),
      name: name,
      url: url,
      durationSeconds: numOf(d['duration_seconds'] ?? d['duration']),
    );
  }
}
