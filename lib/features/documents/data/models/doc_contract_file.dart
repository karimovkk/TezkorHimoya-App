import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';

/// Eski so'rovlardagi tayyor fayl (`contract_file`). Ba'zilarida fayl
/// `file_base64` ko'rinishida keladi.
///
/// Web: `normDocRequest` → `contractFile`.
class DocContractFile {
  const DocContractFile({
    required this.id,
    required this.fileName,
    required this.mimeType,
    required this.fileBase64,
    required this.inlineUrl,
    required this.downloadUrl,
  });

  final String id;
  final String fileName;
  final String mimeType;
  final String fileBase64;
  final String inlineUrl;
  final String downloadUrl;

  /// `contract_file` obyekt bo'lmasa — null.
  static DocContractFile? tryParse(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final name = str(d['file_name']);
    return DocContractFile(
      id: str(d['id']),
      fileName: name,
      mimeType: strOrNull(d['mime_type']) ?? mimeFromName(name),
      fileBase64: str(d['file_base64']),
      inlineUrl: str(d['inline_url']),
      downloadUrl: str(d['download_url']),
    );
  }
}
