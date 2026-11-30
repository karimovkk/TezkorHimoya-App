import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Yordam xabaridagi fayl (`attachments[]`). Ilova o'zi fayl yubormaydi
/// (web ham `attachments: []` yuboradi) — faqat operator yuborganini ko'rsatadi.
///
/// Web: `law/lib/services/support.ts` → `normSupportMessage().attachments`.
class SupportAttachment {
  const SupportAttachment({required this.name, required this.url, required this.size, required this.mime});

  factory SupportAttachment.fromJson(Map<String, dynamic> j) => SupportAttachment(
        name: str(pickDefined(j, const ['name', 'file_name', 'filename'])).trim(),
        url: str(pickDefined(j, const ['url', 'download_url'])).trim(),
        size: intOf(pickDefined(j, const ['size', 'size_bytes'])),
        mime: str(pickDefined(j, const ['mime', 'content_type'])).trim(),
      );

  final String name;
  final String url;

  /// Bayt (noma'lum — 0).
  final int size;
  final String mime;
}
