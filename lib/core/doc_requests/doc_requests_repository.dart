import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'doc_client.dart';
import 'doc_request.dart';
import 'doc_request_paths.dart';
import 'doc_requests_api.dart';
import 'doc_upload_rules.dart';
import 'picked_doc_file.dart';

final docRequestsRepositoryProvider = Provider<DocRequestsRepository>(
  (ref) => DocRequestsRepository(DocRequestsApi(ref.watch(apiClientProvider))),
);

/// JSON → modellar. Ro'yxat so'rovlari 403 da sessiyaga hodisa yubormaydi
/// ([ApiClient.withSilentForbidden]): bu "imkoniyat ishlamayapti" belgisi
/// (ruxsat o'zgargani emas) — `/auth/me` qayta-qayta o'qilmasin.
class DocRequestsRepository {
  const DocRequestsRepository(this._api);

  final DocRequestsApi _api;

  Future<List<DocRequest>> incoming() async =>
      DocRequest.listFromBody(await ApiClient.withSilentForbidden(() => _api.incoming()));

  Future<List<DocRequest>> outgoing() async =>
      DocRequest.listFromBody(await ApiClient.withSilentForbidden(() => _api.outgoing()));

  /// Javob so'rovning o'zi bo'lmasa (web javobni ishlatmagan) — null.
  Future<DocRequest?> create({required String clientUserId, required String title, String message = ''}) async =>
      DocRequest.itemFromBody(await _api.create(clientUserId: clientUserId, title: title, message: message));

  /// Javob yangilangan so'rov bo'lmasa — null.
  Future<DocRequest?> fulfil(
    String id,
    PickedDocFile file, {
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) async => DocRequest.itemFromBody(await _api.fulfil(id, file, onProgress: onProgress, cancelToken: cancelToken));

  /// Cheklovlar; o'qib bo'lmasa — standart (50 MB, PDF/Word/rasm).
  Future<DocUploadPolicy> policy() async {
    try {
      return DocUploadPolicy.fromJson(await ApiClient.withSilentForbidden(() => _api.policies()));
    } catch (_) {
      return DocUploadPolicy.defaults;
    }
  }

  /// Imzolangan havolaning Bearer bilan ochiladigan yo'li (`relative_url`,
  /// bo'lmasa `url` — faqat API domenida); yo'q bo'lsa null.
  Future<String?> signedPath(String fileId) async {
    final d = dict(await _api.signedUrl(fileId));
    for (final v in [d['relative_url'], d['url'], d['download_url']]) {
      final path = docRequestFilePath(str(v));
      if (path != null) return path;
    }
    return null;
  }

  Future<List<DocClient>> clients() async => DocClient.listFromBody(await _api.clients());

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
}
