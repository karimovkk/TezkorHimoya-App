import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Voqeaga biriktirilgan fayl ("Fayllarim"dagi fayl; backend hali
/// qo'llamaydi — [CalendarCaps.attachments]): identifikator, nom, hajm va
/// yuklash yo'li (faqat API hostidagi yo'l — Bearer bilan ochiladi).
class CalendarAttachment {
  const CalendarAttachment({required this.fileId, this.name = '', this.size = 0, this.mimeType = '', this.path = ''});

  final String fileId;
  final String name;

  /// Bayt (0 — noma'lum).
  final int size;
  final String mimeType;

  /// `download_url` (API hostidagi yo'l yoki to'liq https manzil).
  final String path;

  factory CalendarAttachment.fromJson(Map<String, dynamic> j) {
    final file = dict(j['file']);
    Object? read(List<String> keys) => pick(j, keys) ?? pick(file, keys);
    return CalendarAttachment(
      fileId: str(read(const ['file_id', 'fileId', 'id'])).trim(),
      name: str(read(const ['file_name', 'filename', 'name', 'title'])).trim(),
      size: intOf(read(const ['size', 'file_size'])),
      mimeType: str(read(const ['mime_type', 'content_type'])).trim().toLowerCase(),
      path: str(read(const ['download_url', 'file_url', 'url'])).trim(),
    );
  }
}
