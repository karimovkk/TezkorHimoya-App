import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/advocate_practice.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_rules.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_evidence.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_fields.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_api.dart';

/// Advokatlik amaliyoti va guvohnoma oqimi.
class PracticeRepository {
  const PracticeRepository(this._api);

  final PracticeApi _api;

  Future<AdvocatePractice> practice() async => AdvocatePractice.fromJson(dict(await _api.practice()));

  Future<EvidenceRules> licenseConfig() async => EvidenceRules.fromJson(dict(await _api.licenseConfig())['evidence']);

  Future<LicenseEvidence> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) async =>
      LicenseEvidence.fromJson(dict(await _api.uploadEvidence(file, onProgress: onProgress)));

  Future<LicenseEvidence> evidence(String id) async => LicenseEvidence.fromJson(dict(await _api.evidence(id)));

  /// [sourceId] — qayta yuborishda oxirgi tekshiruv id si.
  Future<void> submit(LicenseFields fields, {required String evidenceId, String? sourceId}) async {
    await _api.submit(fields.toSubmitJson(evidenceId: evidenceId, sourceId: sourceId));
  }
}
