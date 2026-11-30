import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_step.dart';

/// `GET /seller-onboarding/progress` — tasdiqlanmagan sotuvchining ro'yxati.
///
/// 2026-11-23 dan javobda tekshiruv holati ham bor: `review_status` (`none` —
/// ariza yuborilmagan, `submitted` va boshqalar — ariza holati),
/// `review_submission_id` va `verification_status`. Ariza yuborilgan bo'lsa,
/// [status] — `review_status` (bosh sahifa va "Tasdiqdan o'tish" "Hisobingiz
/// tekshiruvda" deydi — ilova qayta ochilganda ham); bo'lmasa eski `status`.
class OnboardingProgress {
  const OnboardingProgress({
    required this.status,
    required this.completedCount,
    required this.totalCount,
    required this.steps,
    this.reviewStatus = '',
    this.reviewSubmissionId = '',
    this.verificationStatus = '',
  });

  /// Ariza holati (`review_status`, yuborilmagan bo'lsa — eski `status`).
  final String status;
  final int completedCount;
  final int totalCount;
  final List<OnboardingStep> steps;

  /// `review_status` (kichik harflarda; '' — kelmadi).
  final String reviewStatus;

  /// `review_submission_id` ('' — ariza yo'q).
  final String reviewSubmissionId;

  /// `verification_status` (kichik harflarda; '' — kelmadi).
  final String verificationStatus;

  /// `review_status` dagi "yuborilmagan" qiymati.
  static const notSubmitted = 'none';

  factory OnboardingProgress.fromJson(Map<String, dynamic> j) {
    final steps = mapList(j['steps'], OnboardingStep.fromJson);
    final review = str(j['review_status']).trim().toLowerCase();
    final submissionId = str(j['review_submission_id']).trim();
    final reviewed = review.isNotEmpty && review != notSubmitted;
    return OnboardingProgress(
      status: reviewed ? review : str(j['status']).trim(),
      completedCount: j['completed_count'] == null
          ? steps.where((s) => s.completed).length
          : intOf(j['completed_count']),
      totalCount: j['total_count'] == null ? steps.length : intOf(j['total_count']),
      steps: steps,
      reviewStatus: review,
      reviewSubmissionId: submissionId,
      verificationStatus: str(j['verification_status']).trim().toLowerCase(),
    );
  }

  /// Hamma qadam bajarilgan — tekshiruvga yuborish mumkin.
  bool get done => totalCount > 0 && completedCount >= totalCount;

  /// Ariza tekshiruvga yuborilgan (`review_status` yuborilgan holatda yoki
  /// ariza id si bor).
  bool get submitted => (reviewStatus.isNotEmpty && reviewStatus != notSubmitted) || reviewSubmissionId.isNotEmpty;

  int get percent => totalCount == 0 ? 0 : ((completedCount / totalCount) * 100).round().clamp(0, 100);
}
