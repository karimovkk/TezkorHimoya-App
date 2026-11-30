import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/upload_form.dart';

/// Advokat yutuqlari (web `achievements.ts`).
class AchievementsApi {
  const AchievementsApi(this._api);

  final ApiClient _api;

  static const _base = '/marketplace/me/achievements';

  Future<dynamic> config() => _api.get('$_base/config');

  /// Versiya ildizlari bo'yicha sahifa.
  Future<dynamic> list({String? status, required int limit, required int offset}) =>
      _api.get(_base, query: {'status': status, 'limit': limit, 'offset': offset});

  /// Yangi yutuq yoki yangi versiya.
  Future<dynamic> create(Map<String, dynamic> body) => _api.post(_base, body: body);

  /// Bitta so'rovda bitta dalil fayl.
  Future<dynamic> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) =>
      _api.upload('$_base/evidence', () => uploadForm(file), onProgress: onProgress);
}
