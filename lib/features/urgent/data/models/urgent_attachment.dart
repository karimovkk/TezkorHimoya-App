import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Biriktirilgan fayl yoki ovozli xabar (`payload.files[]`,
/// `payload.voice_messages[]`, `payload.result_files[]`).
///
/// Web: `normUrgentAttachment` (`lib/services/backend.ts`). Element matn
/// (havola) yoki obyekt bo'lishi mumkin.
class UrgentAttachment {
  const UrgentAttachment({
    required this.id,
    required this.name,
    required this.url,
    required this.size,
    required this.contentType,
    required this.uploadedAt,
    required this.durationSeconds,
  });

  final String id;
  final String name;

  /// Backend havolasi (nisbiy yoki to'liq). Faqat `ApiClient.download` bilan ochiladi.
  final String url;
  final int size;
  final String contentType;
  final DateTime? uploadedAt;

  /// Ovozli xabar davomiyligi (soniya).
  final int durationSeconds;

  static String _lastSegment(String url) {
    final last = url.split('/').last;
    return last.isNotEmpty ? last : url;
  }

  /// Havola ham, nom ham bo'lmasa null.
  static UrgentAttachment? fromJson(Object? v) {
    if (v is String) {
      final s = v.trim();
      if (s.isEmpty) return null;
      return UrgentAttachment(
        id: '',
        name: _lastSegment(s),
        url: s,
        size: 0,
        contentType: '',
        uploadedAt: null,
        durationSeconds: 0,
      );
    }
    if (v is! Map) return null;
    final d = dict(v);
    final url = str(pick(d, const ['url', 'file_url', 'download_url', 'path'])).trim();
    var name = str(pick(d, const ['name', 'file_name', 'filename', 'title'])).trim();
    if (name.isEmpty && url.isNotEmpty) name = _lastSegment(url);
    if (url.isEmpty && name.isEmpty) return null;
    return UrgentAttachment(
      id: str(d['id']).trim(),
      name: name,
      url: url,
      size: intOf(pick(d, const ['size', 'file_size'])),
      contentType: str(pick(d, const ['content_type', 'mime_type'])).trim(),
      uploadedAt: dateOf(pick(d, const ['uploaded_at', 'created_at'])),
      durationSeconds: intOf(pick(d, const ['duration_seconds', 'duration'])),
    );
  }

  static List<UrgentAttachment> listFromJson(Object? v) =>
      listOf(v).map(UrgentAttachment.fromJson).whereType<UrgentAttachment>().toList();
}
