import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Tayyor hujjat fayli: yakunlash/yuklash javobidagi `file` yoki hujjat
/// so'rovidagi `contract_file`.
///
/// Web: `finalizeDocumentRequest`, `fulfillLawyerDocumentRequestFile`,
/// `normDocRequest.contractFile` (`law/lib/services/backend.ts`).
class DocFinalFile {
  const DocFinalFile({
    required this.fileName,
    required this.mimeType,
    required this.downloadUrl,
    required this.inlineUrl,
    required this.format,
  });

  final String fileName;
  final String mimeType;
  final String downloadUrl;
  final String inlineUrl;

  /// `docx`, `pdf` ('' — aytilmagan).
  final String format;

  String get url => downloadUrl.isNotEmpty ? downloadUrl : inlineUrl;

  /// Havolasiz bo'lsa null.
  static DocFinalFile? tryParse(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final file = DocFinalFile(
      fileName: str(d['file_name']),
      mimeType: str(d['mime_type']),
      downloadUrl: str(d['download_url']),
      inlineUrl: str(d['inline_url']),
      format: str(d['format']),
    );
    return file.url.isEmpty ? null : file;
  }
}
