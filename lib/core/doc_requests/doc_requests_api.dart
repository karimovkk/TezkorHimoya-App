import 'package:dio/dio.dart' show CancelToken, FormData, MultipartFile;

import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'picked_doc_file.dart';

/// `/workspace/document-requests` (web `law/lib/services/backend.ts`
/// `requestClientDocument`, `listWorkspaceDocRequests`, `fulfillDocRequest`).
///
/// **Haqiqiy so'rov:** yaratish va yuklash production'da mijozga haqiqiy xabar
/// yuboradi — avtomatik testlar, ko'rinishlar va sayohatlar bu yo'llarni
/// hech qachon chaqirmaydi (soxta [ApiClient]); qo'lda — faqat test hisoblar.
class DocRequestsApi {
  const DocRequestsApi(this._api);

  final ApiClient _api;

  static const base = '/workspace/document-requests';

  /// Mijozga kelgan so'rovlar.
  Future<dynamic> incoming() => _api.get(base);

  /// Advokat yuborgan so'rovlar.
  Future<dynamic> outgoing() => _api.get(base, query: const {'role': 'requester'});

  /// Hujjat so'rash: `{client_user_id, title, message?}` — nomdagi bo'shliqlar
  /// yig'iladi, izoh bo'sh bo'lsa yuborilmaydi.
  Future<dynamic> create({required String clientUserId, required String title, String message = ''}) {
    final note = message.trim();
    return _api.post(
      base,
      body: {
        'client_user_id': clientUserId,
        'title': title.trim().replaceAll(RegExp(r'\s+'), ' '),
        if (note.isNotEmpty) 'message': note,
      },
    );
  }

  /// Mijoz hujjatni yuboradi: multipart, yagona maydon `file`.
  Future<dynamic> fulfil(
    String id,
    PickedDocFile file, {
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) => _api.upload(
    '$base/${Uri.encodeComponent(id)}/fulfill',
    () => FormData.fromMap({'file': MultipartFile.fromFileSync(file.path, filename: file.name)}),
    onProgress: onProgress,
    cancelToken: cancelToken,
  );

  /// Advokat uchun zaxira: faylning 15 daqiqalik havolasi (`relative_url` — Bearer bilan).
  Future<dynamic> signedUrl(String fileId) => _api.post('/workspace/files/${Uri.encodeComponent(fileId)}/signed-url');

  /// Yuklash cheklovlari (`workspace.file_max_mb`, `allowed_extensions`).
  Future<dynamic> policies() => _api.get('/platform/policies');

  /// Advokatning mijozlari (yangi so'rov uchun tanlash).
  Future<dynamic> clients() => _api.get('/lawyers/me/clients');

  /// Faylni Bearer bilan yuklab oladi ([path] — `docRequestFilePath` dan o'tgan yo'l).
  Future<DownloadedFile> download(String path) => _api.download(path);

  /// Imzolangan havola — Authorization'siz.
  Future<DownloadedFile> downloadSigned(String path) => _api.download(path, authorized: false);
}
