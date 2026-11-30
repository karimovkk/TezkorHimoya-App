import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_evidence.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_fields.dart';

/// Guvohnoma yuborish oqimi: fayl, dastur o'qishi, maydonlar va yuborish.
class LicenseFlowState {
  const LicenseFlowState({
    this.evidence,
    this.uploading = false,
    this.progress = 0,
    this.fileError,
    this.fileIssue = '',
    this.fields = const LicenseFields(),
    this.suggested = const {},
    this.revision = 0,
    this.submitting = false,
  });

  final LicenseEvidence? evidence;
  final bool uploading;

  /// 0..1.
  final double progress;

  /// Yuklashdagi server xatosi.
  final Object? fileError;

  /// Mahalliy tekshiruv: `type` | `size` | ''.
  final String fileIssue;
  final LicenseFields fields;

  /// Dastur taklif qilgan (hali tahrirlanmagan) maydonlar: `holder_name`, ...
  final Set<String> suggested;

  /// Maydonlar takliflar bilan to'ldirilganda oshadi (UI matnni yangilaydi).
  final int revision;
  final bool submitting;

  bool get reading => evidence?.reading ?? false;

  LicenseFlowState copyWith({
    LicenseEvidence? evidence,
    bool clearEvidence = false,
    bool? uploading,
    double? progress,
    Object? fileError,
    bool clearFileError = false,
    String? fileIssue,
    LicenseFields? fields,
    Set<String>? suggested,
    int? revision,
    bool? submitting,
  }) => LicenseFlowState(
    evidence: clearEvidence ? null : (evidence ?? this.evidence),
    uploading: uploading ?? this.uploading,
    progress: progress ?? this.progress,
    fileError: clearFileError ? null : (fileError ?? this.fileError),
    fileIssue: fileIssue ?? this.fileIssue,
    fields: fields ?? this.fields,
    suggested: suggested ?? this.suggested,
    revision: revision ?? this.revision,
    submitting: submitting ?? this.submitting,
  );
}
