import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_fields.dart';

/// Yuklangan guvohnoma va dastur o'qigan qiymatlar
/// (`POST`/`GET /marketplace/me/advocate-license/evidence`).
class LicenseEvidence {
  const LicenseEvidence({required this.id, required this.fileName, required this.state, required this.suggested});

  final String id;
  final String fileName;

  /// `processing` | `analyzed` | `manual_review_required` | `other`.
  final String state;

  /// Faqat taklif: sotuvchi tekshiradi va tuzatadi.
  final LicenseFields suggested;

  static const processing = 'processing';
  static const analyzed = 'analyzed';
  static const manualReview = 'manual_review_required';
  static const other = 'other';

  factory LicenseEvidence.fromJson(Map<String, dynamic> j) {
    final s = str(j['status']).trim();
    return LicenseEvidence(
      id: str(j['id']).trim(),
      fileName: str(j['file_name']).trim(),
      state: s == processing || s == analyzed || s == manualReview ? s : other,
      suggested: LicenseFields.fromJson(j['extracted_fields']),
    );
  }

  bool get reading => state == processing;

  /// Guvohnoma faylini yuklab olish (Bearer). `/me` ostida EMAS.
  String get downloadPath => '/marketplace/advocate-license/evidence/${Uri.encodeComponent(id)}/download';
}
