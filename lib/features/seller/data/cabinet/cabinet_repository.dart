import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Onboarding, tekshiruv so'rovi va himoyalangan fayllar.
class CabinetRepository {
  const CabinetRepository(this._api);

  final CabinetApi _api;

  /// Onboarding hujjati: 15 MB gacha PDF/JPG/PNG.
  static const documentMaxBytes = 15 * 1024 * 1024;
  static const documentExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  Future<OnboardingProgress> onboardingProgress() async =>
      OnboardingProgress.fromJson(dict(await _api.onboardingProgress()));

  /// Advokat — `license`, yurist — `diploma` (web `OnboardingProgress.tsx`).
  Future<void> uploadOnboardingDocument(
    UploadFile file, {
    required bool advocate,
    void Function(double fraction)? onProgress,
  }) async {
    await _api.uploadOnboardingDocument(file, documentType: advocate ? 'license' : 'diploma', onProgress: onProgress);
  }

  /// Tekshiruvga yuboradi; javob holati (standart `submitted`).
  Future<String> submitOnboarding() async {
    final d = dict(await _api.submitOnboarding());
    return strOrNull(d['status']) ?? 'submitted';
  }

  Future<void> requestVerification() => _api.requestVerification();

  Future<DownloadedFile> download(String path) => _api.download(path);
}
