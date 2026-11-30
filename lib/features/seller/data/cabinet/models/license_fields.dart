import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Guvohnoma maydonlari (`extracted_fields` va `submit` tanasi bilan bir xil nomlar).
class LicenseFields {
  const LicenseFields({
    this.holderName = '',
    this.certificateNumber = '',
    this.licenseNumber = '',
    this.issuingAuthority = '',
    this.statusStartedAt = '',
  });

  final String holderName;
  final String certificateNumber;
  final String licenseNumber;
  final String issuingAuthority;

  /// `YYYY-MM-DD`.
  final String statusStartedAt;

  factory LicenseFields.fromJson(Object? raw) {
    final d = dict(raw);
    return LicenseFields(
      holderName: str(d['holder_name']).trim(),
      certificateNumber: str(d['certificate_number']).trim(),
      licenseNumber: str(d['license_number']).trim(),
      issuingAuthority: str(d['issuing_authority']).trim(),
      statusStartedAt: dayOf(d['advocate_status_started_at']),
    );
  }

  /// Maydon kalitlari (server nomlari bilan).
  static const keys = [
    'holder_name',
    'certificate_number',
    'license_number',
    'issuing_authority',
    'advocate_status_started_at',
  ];

  String valueOf(String key) => switch (key) {
        'holder_name' => holderName,
        'certificate_number' => certificateNumber,
        'license_number' => licenseNumber,
        'issuing_authority' => issuingAuthority,
        'advocate_status_started_at' => statusStartedAt,
        _ => '',
      };

  LicenseFields withValue(String key, String value) => LicenseFields(
        holderName: key == 'holder_name' ? value : holderName,
        certificateNumber: key == 'certificate_number' ? value : certificateNumber,
        licenseNumber: key == 'license_number' ? value : licenseNumber,
        issuingAuthority: key == 'issuing_authority' ? value : issuingAuthority,
        statusStartedAt: key == 'advocate_status_started_at' ? value : statusStartedAt,
      );

  /// Birinchi yetishmayotgan maydon (web `licenseIssue`); '' — tayyor.
  /// [today] — `YYYY-MM-DD`.
  String issue(String today) {
    if (holderName.trim().length < 2) return 'holder_name';
    if (certificateNumber.trim().isEmpty) return 'certificate_number';
    if (issuingAuthority.trim().length < 2) return 'issuing_authority';
    if (statusStartedAt.isEmpty || statusStartedAt.compareTo(today) > 0) return 'advocate_status_started_at';
    return '';
  }

  /// `POST /marketplace/me/advocate-license/submit` tanasi.
  Map<String, dynamic> toSubmitJson({required String evidenceId, String? sourceId}) => {
        'source_id': (sourceId == null || sourceId.isEmpty) ? null : sourceId,
        'evidence_id': evidenceId,
        'holder_name': holderName.trim(),
        'certificate_number': certificateNumber.trim(),
        'license_number': licenseNumber.trim(),
        'issuing_authority': issuingAuthority.trim(),
        'advocate_status_started_at': statusStartedAt.length > 10 ? statusStartedAt.substring(0, 10) : statusStartedAt,
      };
}
