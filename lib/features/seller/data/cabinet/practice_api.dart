import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/upload_form.dart';

/// Advokatlik amaliyoti va guvohnoma (web `advocatePractice.ts`).
class PracticeApi {
  const PracticeApi(this._api);

  final ApiClient _api;

  static const _license = '/marketplace/me/advocate-license';

  /// Holat va staj (faqat o'qish).
  Future<dynamic> practice() => _api.get('/marketplace/me/advocate-practice');

  /// Guvohnoma fayli qoidalari.
  Future<dynamic> licenseConfig() => _api.get('$_license/config');

  /// Guvohnoma faylini yuklash (multipart `file`); dastur uni o'qiydi.
  Future<dynamic> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) =>
      _api.upload('$_license/evidence', () => uploadForm(file), onProgress: onProgress);

  /// Dastur o'qishini kuzatish.
  Future<dynamic> evidence(String id) => _api.get('$_license/evidence/${Uri.encodeComponent(id)}');

  /// Ma'lumotlarni operator tekshiruviga yuborish.
  Future<dynamic> submit(Map<String, dynamic> body) => _api.post('$_license/submit', body: body);
}
