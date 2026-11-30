import 'package:dio/dio.dart' show CancelToken, DioMediaType, FormData, MultipartFile;

import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/workspace/workspace_upload.dart';

/// Advokat/yuristning ish fayllari (`/workspace/*`, 1 GB): papkalar, fayllar,
/// imzolangan havola, versiyalar va izohlar. Faqat tasdiqlangan advokat,
/// yurist va advokatlik tuzilmasiga ochiq (boshqalarga 403).
///
/// Web: `law/lib/services/backend.ts` (`getWorkspaceTree`, `createFolder`,
/// `updateFolder`, `deleteFolder`, `updateFile`, `deleteFile`,
/// `uploadWorkspaceFile`, `getWorkspaceFileSignedUrl`, `listFileVersions`,
/// `addFileVersion`, `listFileComments`, `addFileComment`, `getPlatformPolicies`).
class WorkspaceApi {
  const WorkspaceApi(this._api);

  final ApiClient _api;

  static String _enc(String id) => Uri.encodeComponent(id);

  /// Hamma papka, fayl va xotira. [caseId] — faqat shu ishning fayllari.
  Future<dynamic> tree({String caseId = ''}) => _api.get('/workspace/tree', query: {'case_id': caseId});

  /// Yangi papka: `{name, parent_id?, case_id?}`.
  Future<dynamic> createFolder({required String name, String parentId = '', String caseId = ''}) => _api.post(
    '/workspace/folders',
    body: {'name': name, if (parentId.isNotEmpty) 'parent_id': parentId, if (caseId.isNotEmpty) 'case_id': caseId},
  );

  /// Papkani o'zgartirish: `{name}`, `{starred}` yoki `{parent_id}` (null — eng yuqori daraja).
  Future<dynamic> patchFolder(String id, Map<String, dynamic> patch) =>
      _api.patch('/workspace/folders/${_enc(id)}', body: patch);

  /// Papkani ichidagilari bilan o'chirish → `{deleted, deleted_folders, deleted_files}`.
  Future<dynamic> deleteFolder(String id) => _api.delete('/workspace/folders/${_enc(id)}');

  /// Faylni o'zgartirish: `{file_name}`, `{starred}` yoki `{folder_id}` (null — eng yuqori daraja).
  Future<dynamic> patchFile(String id, Map<String, dynamic> patch) =>
      _api.patch('/workspace/files/${_enc(id)}', body: patch);

  Future<dynamic> deleteFile(String id) => _api.delete('/workspace/files/${_enc(id)}');

  /// Multipart yuklash (`file`, `folder_id?`, `case_id?`); javob — fayl.
  /// 413 — xotira chegarasi to'ldi.
  Future<dynamic> upload(
    PickedDocFile file, {
    String folderId = '',
    String caseId = '',
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) => _api.upload(
    '/workspace/files/upload',
    () => FormData.fromMap({
      'file': MultipartFile.fromFileSync(file.path, filename: file.name, contentType: _mediaType(file.ext)),
      if (folderId.isNotEmpty) 'folder_id': folderId,
      if (caseId.isNotEmpty) 'case_id': caseId,
    }),
    onProgress: onProgress,
    cancelToken: cancelToken,
  );

  /// 15 daqiqalik havola (`relative_url` — Bearer bilan yuklanadi).
  Future<dynamic> signedUrl(String fileId) => _api.post('/workspace/files/${_enc(fileId)}/signed-url');

  /// Faylni Bearer bilan yuklab olish ([path] — `docRequestFilePath` dan o'tgan yo'l).
  Future<DownloadedFile> download(String path) => _api.download(path);

  /// Imzolangan havola — Authorization'siz.
  Future<DownloadedFile> downloadSigned(String path) => _api.download(path, authorized: false);

  Future<dynamic> versions(String fileId) => _api.get('/workspace/files/${_enc(fileId)}/versions');

  /// Versiya qo'shish: `{file_url?, note?}` (bo'shlari yuborilmaydi).
  Future<dynamic> addVersion(String fileId, {String fileUrl = '', String note = ''}) => _api.post(
    '/workspace/files/${_enc(fileId)}/versions',
    body: {if (fileUrl.isNotEmpty) 'file_url': fileUrl, if (note.isNotEmpty) 'note': note},
  );

  Future<dynamic> comments(String fileId) => _api.get('/workspace/files/${_enc(fileId)}/comments');

  Future<dynamic> addComment(String fileId, String text) =>
      _api.post('/workspace/files/${_enc(fileId)}/comments', body: {'text': text});

  /// Yuklash cheklovlari (ochiq yo'l).
  Future<dynamic> policies() => _api.get('/platform/policies');

  /// Matnga o'girish (MOBILE STT 2026-11-23 §4.4): 1–20 ta fayl, `language` —
  /// `auto` | `uz` | `ru`. Javob 202 `{items, queued}`; tayyorlari darhol
  /// qaytadi, faol ish takrorlanmaydi. Bitta yaroqsiz fayl butun so'rovni rad
  /// etadi (403/404/415).
  Future<dynamic> transcribe(List<String> fileIds, {String language = 'auto'}) =>
      _api.post('/workspace/files/transcribe', body: {'file_ids': fileIds, 'language': language});

  /// Bitta faylning matni va holati: `{file_id, file_name, …transcript}`.
  Future<dynamic> transcript(String fileId) => _api.get('/workspace/files/${_enc(fileId)}/transcript');

  // ── Bo'laklab yuklash (MD 2026-11-26 §15) ─────────────────────────
  /// `{file_name, mime_type, size, sha256, folder_id?, case_id?}` → `{upload_id, part_size, parts_count,
  /// expires_at, received_parts}`.
  Future<dynamic> startUpload(Map<String, dynamic> body) => _api.post('/workspace/uploads', body: body);

  Future<dynamic> uploadStatus(String uploadId) => _api.get('/workspace/uploads/${_enc(uploadId)}');

  /// Bitta bo'lak — xom baytlar (0 dan raqamlanadi).
  Future<dynamic> uploadPart(String uploadId, int part, List<int> bytes, {CancelToken? cancelToken}) => _api.send(
    'PUT',
    '/workspace/uploads/${_enc(uploadId)}/parts/$part',
    body: bytes,
    headers: const {'Content-Type': 'application/octet-stream'},
    receiveTimeout: ApiClient.longReceiveTimeout,
    cancelToken: cancelToken,
  );

  /// Yakunlash: to'liq nazorat yig'indisi, qoidalar va xotira tekshiriladi; javob — oddiy fayl obyekti.
  Future<dynamic> completeUpload(String uploadId) =>
      _api.post('/workspace/uploads/${_enc(uploadId)}/complete', receiveTimeout: ApiClient.longReceiveTimeout);

  /// Kengaytma bo'yicha MIME ('' — noma'lum).
  static String mimeOf(String ext) => _mediaType(ext)?.mimeType ?? '';

  /// Fayl turi (multipart qismi): backend MIME turini ham ko'radi (jadval — yadroda, [WorkspaceUpload.mimeOf]).
  static DioMediaType? _mediaType(String ext) => WorkspaceUpload.mediaTypeOf(ext);
}
