import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// "Yuridik hujjatlarim" qatoridagi tayyor fayl ma'lumoti. Fayl o'zi har
/// doim `GET /document-requests/{id}/file` orqali (Bearer bilan) olinadi.
class DocFlowFile {
  const DocFlowFile({
    required this.ready,
    required this.downloadUrl,
    required this.inlineUrl,
    required this.format,
  });

  final bool ready;
  final String downloadUrl;
  final String inlineUrl;

  /// `pdf`, `docx`.
  final String format;

  factory DocFlowFile.fromJson(Map<String, dynamic> file, Map<String, dynamic> actions) => DocFlowFile(
        ready: boolOf(file['ready']),
        downloadUrl: strOrNull(file['download_url']) ?? str(actions['file_download_url']),
        inlineUrl: str(file['inline_url']),
        format: str(file['format']),
      );
}
