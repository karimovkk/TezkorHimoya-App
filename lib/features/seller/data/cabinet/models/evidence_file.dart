import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Yuklangan dalil fayl: `{id, file_name, mime_type, size, download_url}`.
class EvidenceFile {
  const EvidenceFile({
    required this.id,
    required this.fileName,
    required this.mimeType,
    required this.size,
    required this.downloadUrl,
  });

  final String id;
  final String fileName;
  final String mimeType;
  final num? size;

  /// Server bergan havola ('' — standart yo'l ishlatiladi).
  final String downloadUrl;

  factory EvidenceFile.fromJson(Map<String, dynamic> j) => EvidenceFile(
        id: str(j['id']).trim(),
        fileName: str(j['file_name']).trim(),
        mimeType: str(j['mime_type']).trim(),
        size: numOrNull(j['size']),
        downloadUrl: str(j['download_url']).trim(),
      );

  /// Ro'yxatdagi fayllar (`id` siz bo'lganlari tashlanadi).
  static List<EvidenceFile> listOfJson(Object? raw) =>
      mapList(raw, EvidenceFile.fromJson).where((e) => e.id.isNotEmpty).toList();
}
