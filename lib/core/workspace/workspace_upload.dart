import 'package:dio/dio.dart' show CancelToken, DioMediaType, FormData, MultipartFile;

import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// "Fayllarim"ga yuklash — yadro qismi. Bo'limlar bir-birini import qilmaydi: masalan, mijoz formasi holatga oid
/// hujjatlarni mijoz papkasiga shu yo'l bilan yuklaydi (2026-11-28, egasi); "Fayllarim" bo'limi ham MIME turini
/// shu yerdan oladi.
abstract final class WorkspaceUpload {
  /// Kengaytma (nuqtasiz, kichik harf) bo'yicha MIME ('' — noma'lum). Backend multipart qismining turini ham ko'radi.
  static String mimeOf(String ext) => switch (ext.toLowerCase()) {
    'pdf' => 'application/pdf',
    'doc' => 'application/msword',
    'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls' => 'application/vnd.ms-excel',
    'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt' => 'application/vnd.ms-powerpoint',
    'pptx' => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'rtf' => 'application/rtf',
    'odt' => 'application/vnd.oasis.opendocument.text',
    'ods' => 'application/vnd.oasis.opendocument.spreadsheet',
    'txt' => 'text/plain',
    'csv' => 'text/csv',
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'gif' => 'image/gif',
    'mp3' => 'audio/mpeg',
    'm4a' => 'audio/mp4',
    'wav' => 'audio/wav',
    'ogg' || 'opus' => 'audio/ogg',
    'aac' => 'audio/aac',
    'amr' => 'audio/amr',
    'flac' => 'audio/flac',
    '3gp' => 'video/3gpp',
    'webm' => 'video/webm',
    'mp4' => 'video/mp4',
    'mov' => 'video/quicktime',
    'zip' => 'application/zip',
    _ => '',
  };

  /// Multipart qismining turi (noma'lum kengaytma — null, Dio o'zi qo'yadi).
  static DioMediaType? mediaTypeOf(String ext) {
    final mime = mimeOf(ext);
    return mime.isEmpty ? null : DioMediaType.parse(mime);
  }

  /// `POST /workspace/files/upload` (`file`, `folder_id`) — bitta fayl shu papkaga; javob — fayl yozuvi.
  /// 413 — xotira chegarasi to'ldi (xato [ApiClient] dagidek `ApiError` bo'lib chiqadi).
  static Future<dynamic> toFolder(
    ApiClient api,
    PickedDocFile file, {
    required String folderId,
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) => api.upload(
    '/workspace/files/upload',
    () => FormData.fromMap({
      'file': MultipartFile.fromFileSync(file.path, filename: file.name, contentType: mediaTypeOf(file.ext)),
      if (folderId.isNotEmpty) 'folder_id': folderId,
    }),
    onProgress: onProgress,
    cancelToken: cancelToken,
  );
}
