import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request_paths.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/file_comment.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/file_version.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_folder.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_tree.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/data/resumable_upload.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_api.dart';

final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  // Tugallanmagan yuklashlar telefonda (ombor ulanmagan muhitda — xotirada).
  ResumableUploadStore store;
  try {
    final prefs = ref.watch(prefsProvider);
    store = JsonResumableUploadStore(() => prefs.resumableUploads, prefs.setResumableUploads);
  } catch (_) {
    store = MemoryResumableUploadStore();
  }
  return WorkspaceRepository(WorkspaceApi(ref.watch(apiClientProvider)), store: store);
});

/// Papka o'chirilganda backend aytgan son (`deleted_folders`, `deleted_files`).
typedef WorkspaceDeleted = ({int folders, int files});

/// JSON → modellar. Fayl faqat o'z backendimizdan va Bearer bilan yuklanadi
/// ([docRequestFilePath] — begona domen va shubhali yo'l rad etiladi).
class WorkspaceRepository {
  WorkspaceRepository(this._api, {ResumableUploadStore? store})
    : _resumable = ResumableUploader(_api, store ?? MemoryResumableUploadStore());

  final ResumableUploader _resumable;

  /// Backendda bo'laklab yuklash yo'qligi bilindi (ilova ishlab turguncha).
  static bool _resumableOff = false;

  /// Shundan katta fayl bo'laklab yuklanadi (bo'lak — 5 MiB; kichigi bitta so'rovda tezroq).
  static const resumableFrom = 5 * 1024 * 1024;

  final WorkspaceApi _api;

  Future<WorkspaceTree> tree({String caseId = ''}) async => WorkspaceTree.fromJson(await _api.tree(caseId: caseId));

  Future<WorkspaceFolder> createFolder({required String name, String parentId = '', String caseId = ''}) async =>
      WorkspaceFolder.fromJson(dict(await _api.createFolder(name: name, parentId: parentId, caseId: caseId)));

  Future<WorkspaceFolder> renameFolder(String id, String name) async =>
      WorkspaceFolder.fromJson(dict(await _api.patchFolder(id, {'name': name})));

  Future<WorkspaceFolder> starFolder(String id, bool starred) async =>
      WorkspaceFolder.fromJson(dict(await _api.patchFolder(id, {'starred': starred})));

  /// [parentId] '' — eng yuqori darajaga (`parent_id: null`).
  Future<WorkspaceFolder> moveFolder(String id, String parentId) async =>
      WorkspaceFolder.fromJson(dict(await _api.patchFolder(id, {'parent_id': parentId.isEmpty ? null : parentId})));

  Future<WorkspaceDeleted> deleteFolder(String id) async {
    final d = dict(await _api.deleteFolder(id));
    return (folders: intOf(d['deleted_folders']), files: intOf(d['deleted_files']));
  }

  Future<WorkspaceFile> renameFile(String id, String name) async =>
      WorkspaceFile.fromJson(dict(await _api.patchFile(id, {'file_name': name})));

  Future<WorkspaceFile> starFile(String id, bool starred) async =>
      WorkspaceFile.fromJson(dict(await _api.patchFile(id, {'starred': starred})));

  /// [folderId] '' — eng yuqori darajaga (`folder_id: null`).
  Future<WorkspaceFile> moveFile(String id, String folderId) async =>
      WorkspaceFile.fromJson(dict(await _api.patchFile(id, {'folder_id': folderId.isEmpty ? null : folderId})));

  Future<void> deleteFile(String id) => _api.deleteFile(id);

  Future<WorkspaceFile> upload(
    PickedDocFile file, {
    String folderId = '',
    String caseId = '',
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) async {
    // Katta fayl (MD 2026-11-26 §15): bo'laklab, uzilsa o'sha joydan davom etadi.
    if (!_resumableOff && file.size > resumableFrom) {
      try {
        final body = await _resumable.upload(
          file,
          folderId: folderId,
          caseId: caseId,
          onProgress: onProgress,
          cancelToken: cancelToken,
        );
        return WorkspaceFile.fromJson(body);
      } on ResumableUnsupported {
        _resumableOff = true;
      }
    }
    final body = dict(
      await _api.upload(file, folderId: folderId, caseId: caseId, onProgress: onProgress, cancelToken: cancelToken),
    );
    // Javob fayl o'zi yoki `{file: …}` ichida.
    return WorkspaceFile.fromJson(body['file'] is Map ? dict(body['file']) : body);
  }

  /// Imzolangan havolaning yo'li (faqat o'z backendimiz; null — yaroqli havola yo'q).
  Future<String?> signedPath(String fileId) async {
    final d = dict(await _api.signedUrl(fileId));
    for (final v in [d['relative_url'], d['url'], d['download_url']]) {
      final path = docRequestFilePath(str(v));
      if (path != null) return path;
    }
    return null;
  }

  Future<DownloadedFile> download(String path) => _api.download(path);

  /// Imzolangan havola orqali (MD 2026-11-26 §3): havola 900 s yashaydi va Authorization'siz ochiladi; eskirgan
  /// bo'lsa (401) — bir marta yangisi so'raladi. Havola berilmasa — null.
  Future<DownloadedFile?> downloadSigned(String fileId) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final path = await signedPath(fileId);
      if (path == null) return null;
      try {
        return await _api.downloadSigned(path);
      } on ApiError catch (e) {
        if (e.status != 401 || attempt == 1) rethrow;
      }
    }
    return null;
  }

  Future<List<FileVersion>> versions(String fileId) async => FileVersion.listFromBody(await _api.versions(fileId));

  Future<FileVersion> addVersion(String fileId, {String note = ''}) async =>
      FileVersion.fromJson(dict(await _api.addVersion(fileId, note: note)));

  Future<List<FileComment>> comments(String fileId) async => FileComment.listFromBody(await _api.comments(fileId));

  Future<FileComment> addComment(String fileId, String text) async =>
      FileComment.fromJson(dict(await _api.addComment(fileId, text)));

  Future<WorkspacePolicy> policy() async => WorkspacePolicy.fromJson(await _api.policies());

  /// Matnga o'girishni so'raydi (1–20 ta, takrorlar olib tashlangan).
  Future<WsTranscribeResult> transcribe(List<String> fileIds, WsSttLanguage language) async {
    final ids = <String>{
      for (final id in fileIds)
        if (id.trim().isNotEmpty) id.trim(),
    }.toList();
    return WsTranscribeResult.fromJson(await _api.transcribe(ids, language: language.code), language: language);
  }

  Future<WsTranscript> transcript(String fileId) async =>
      WsTranscript.fromJson(await _api.transcript(fileId), fileId: fileId);
}
