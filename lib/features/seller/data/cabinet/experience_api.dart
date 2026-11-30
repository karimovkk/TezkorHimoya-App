import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/upload_form.dart';

/// Tajriba yozuvlari (web `experience.ts`).
class ExperienceApi {
  const ExperienceApi(this._api);

  final ApiClient _api;

  static const _base = '/marketplace/me/experience';
  static String _id(String id) => Uri.encodeComponent(id);

  Future<dynamic> list() => _api.get(_base, query: {'limit': 50, 'offset': 0});

  /// Yangi yozuv yoki yangi versiya.
  Future<dynamic> create(Map<String, dynamic> body) => _api.post(_base, body: body);

  Future<dynamic> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) =>
      _api.upload('$_base/evidence', () => uploadForm(file), onProgress: onProgress);

  /// Tekshiruvdagi versiyani bekor qilish.
  Future<dynamic> cancel(String id) => _api.post('$_base/${_id(id)}/cancel');

  Future<dynamic> history(String id) => _api.get('$_base/${_id(id)}/history');

  /// `GET /marketplace/me/rating` — tasdiqlangan tajriba yillari shu yerda
  /// (web `ExperiencePanel` xulosasi).
  /// [lang] (`uz`/`ru`/`en`, MD 2026-11-26 §7) — tushuntirish matnlari shu tilda; '' — yuborilmaydi.
  Future<dynamic> myRating({String lang = ''}) =>
      _api.get('/marketplace/me/rating', query: lang.isEmpty ? null : {'lang': lang});
}
