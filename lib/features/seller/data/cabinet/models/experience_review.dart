import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Operator qarori (tajriba tarixidagi `reviews[]`, web `reviewOf`).
class ExperienceReview {
  const ExperienceReview({
    required this.id,
    required this.decision,
    required this.reason,
    required this.reviewedAt,
    this.reviewer = '',
  });

  final String id;

  /// `approved` | `rejected` | `changes_requested` | ''.
  final String decision;
  final String reason;
  final DateTime? reviewedAt;

  /// Qaror chiqargan tekshiruvchining ismi (backend bersa; `reviews[]` da
  /// shakli qat'iy emas — web kabi `reviewer.name`, `reviewed_by.name`,
  /// `reviewer_name`, `reviewed_by_name`). Faqat `reviewed_by_user_id` kelsa —
  /// ism yo'q, id ko'rsatilmaydi.
  final String reviewer;

  static const decided = {'approved', 'rejected', 'changes_requested'};

  factory ExperienceReview.fromJson(Map<String, dynamic> j) {
    final d = str(j['decision']).trim();
    return ExperienceReview(
      id: str(j['id']),
      decision: decided.contains(d) ? d : '',
      reason: str(j['reason']).trim(),
      reviewedAt: dateOf(j['reviewed_at']),
      reviewer: str(
        firstNonNull([
          dict(j['reviewer'])['name'],
          dict(j['reviewed_by'])['name'],
          j['reviewer_name'],
          j['reviewed_by_name'],
        ]),
      ).trim(),
    );
  }
}
