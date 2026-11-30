import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_history.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Tajriba yozuvlari.
class ExperienceRepository {
  const ExperienceRepository(this._api);

  final ExperienceApi _api;

  /// Tajriba dalili: PDF, JPEG, PNG, WebP, DOC, DOCX — 20 MB gacha.
  static const evidenceExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'doc', 'docx'];
  static const evidenceMaxBytes = 20 * 1024 * 1024;

  Future<List<ExperienceGroup>> list() async => ExperienceGroup.listOfJson(await _api.list());

  Future<ExperienceItem?> create(ExperienceInput input) async =>
      ExperienceItem.fromJson(await _api.create(input.toJson()));

  Future<EvidenceFile> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) async =>
      EvidenceFile.fromJson(dict(await _api.uploadEvidence(file, onProgress: onProgress)));

  Future<void> cancel(String id) async {
    await _api.cancel(id);
  }

  Future<ExperienceHistory> history(String id) async => ExperienceHistory.fromJson(dict(await _api.history(id)));

  /// O'z reytingi; sotuvchi profili bo'lmasa (404 `seller_profile_not_found`) — null.
  Future<OwnRating?> myRating({String lang = ''}) async {
    try {
      return OwnRating.fromJson(dict(await _api.myRating(lang: lang)), lang: lang);
    } on ApiError catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  /// Fayl turi yoki hajmi mos emas: `type` / `size`; mos — null.
  static String? evidenceIssue(UploadFile f) {
    if (!evidenceExtensions.contains(f.extension)) return 'type';
    if (f.size > evidenceMaxBytes) return 'size';
    return null;
  }
}
