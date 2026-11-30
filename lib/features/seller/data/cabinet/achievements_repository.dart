import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_page.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Advokat yutuqlari.
class AchievementsRepository {
  const AchievementsRepository(this._api);

  final AchievementsApi _api;

  static const pageSize = 50;

  Future<AchievementConfig> config() async => AchievementConfig.fromJson(dict(await _api.config()));

  Future<AchievementPage> list({String? status, int limit = pageSize, int offset = 0}) async =>
      AchievementPage.fromJson(dict(await _api.list(status: status, limit: limit, offset: offset)));

  Future<Achievement?> create(AchievementInput input) async => Achievement.fromJson(await _api.create(input.toJson()));

  Future<EvidenceFile> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) async =>
      EvidenceFile.fromJson(dict(await _api.uploadEvidence(file, onProgress: onProgress)));
}
