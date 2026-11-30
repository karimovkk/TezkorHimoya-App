import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Hujjat so'rovining asl shablon fayli (`template_file`): yuklab olish
/// havolalari toza nusxaga (`clean-source-file`) qaraydi.
///
/// Web: `normLawyerDocTemplateFile` (`law/lib/services/backend.ts`).
class DocTemplateFile {
  const DocTemplateFile({
    required this.hasFile,
    required this.fileName,
    required this.mimeType,
    required this.downloadUrl,
    required this.inlineUrl,
  });

  final bool hasFile;
  final String fileName;
  final String mimeType;
  final String downloadUrl;
  final String inlineUrl;

  /// Yuklab olish havolasi (`download_url`, bo'lmasa `inline_url`).
  String get url => downloadUrl.isNotEmpty ? downloadUrl : inlineUrl;

  /// `has_file`, `download_url` va `inline_url` yo'q bo'lsa — null.
  static DocTemplateFile? tryParse(Object? v) {
    if (v == null) return null;
    final d = dict(v);
    if (!d.containsKey('has_file') && strOrNull(d['download_url']) == null && strOrNull(d['inline_url']) == null) {
      return null;
    }
    return DocTemplateFile(
      hasFile: boolOf(d['has_file']),
      fileName: str(d['file_name']),
      mimeType: str(d['mime_type']),
      downloadUrl: str(d['download_url']),
      inlineUrl: str(d['inline_url']),
    );
  }
}
