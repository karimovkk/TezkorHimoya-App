import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Ish natijasi fayli. Fayl Bearer bilan `downloadUrl` dan yuklanadi.
///
/// Web: `normResultFile` (`law/lib/services/marketplace.ts`).
class OrderResultFile {
  const OrderResultFile({required this.fileId, required this.fileName, required this.downloadUrl});

  final String fileId;
  final String fileName;
  final String downloadUrl;

  factory OrderResultFile.fromJson(Map<String, dynamic> j) => OrderResultFile(
        fileId: str(j['file_id'] ?? j['id']),
        fileName: str(j['file_name'] ?? j['name']),
        downloadUrl: str(j['download_url'] ?? j['url']),
      );

  /// Nomi yoki havolasi bor fayllar.
  static List<OrderResultFile> listFromJson(Object? v) => mapList(v, OrderResultFile.fromJson)
      .where((f) => f.fileName.isNotEmpty || f.downloadUrl.isNotEmpty)
      .toList();
}
