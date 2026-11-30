import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/upload_form.dart';

/// Kabinet va onboarding so'rovlari (web `backend.ts`). Kabinetning o'zi
/// (`GET /lawyers/me/cabinet`) sessiya orqali yuklanadi.
class CabinetApi {
  const CabinetApi(this._api);

  final ApiClient _api;

  /// `GET /seller-onboarding/progress`.
  Future<dynamic> onboardingProgress() => _api.get('/seller-onboarding/progress');

  /// `POST /seller-onboarding/documents` (multipart: `file`, `document_type`).
  Future<dynamic> uploadOnboardingDocument(
    UploadFile file, {
    required String documentType,
    void Function(double fraction)? onProgress,
  }) => _api.upload(
    '/seller-onboarding/documents',
    () => uploadForm(file, fields: {'document_type': documentType}),
    onProgress: onProgress,
  );

  /// `POST /seller-onboarding/submit` (qadamlar yetishmasa 422).
  Future<dynamic> submitOnboarding() => _api.post('/seller-onboarding/submit');

  /// `POST /lawyers/me/verifications` — qo'lda tekshiruv so'rovi (javob e'tiborsiz).
  Future<void> requestVerification() async {
    await _api.post('/lawyers/me/verifications', body: {'check_type': 'manual'});
  }

  /// Himoyalangan faylni Bearer bilan yuklab oladi.
  Future<DownloadedFile> download(String path) => _api.download(path);
}
