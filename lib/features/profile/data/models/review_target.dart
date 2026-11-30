import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/model_helpers.dart';

/// Baholanishi mumkin bo'lgan yakunlangan ish: `GET /reviews/pending` elementi.
///
/// Web: `listReviewable` (`law/lib/services/backend.ts`).
class ReviewTarget {
  const ReviewTarget({
    required this.id,
    required this.caseId,
    required this.lawyerUserId,
    required this.lawyerName,
    required this.service,
    required this.completedAt,
  });

  final String id;

  /// `POST /reviews` ga `case_id` (null — yuborilmaydi).
  final String? caseId;

  /// `POST /reviews` ga `lawyer_user_id` (null — yuborilmaydi).
  final String? lawyerUserId;
  final String lawyerName;
  final String service;
  final DateTime? completedAt;

  /// Ism oxiridagi texnik ID'siz.
  String get lawyerDisplayName => personName(lawyerName);

  factory ReviewTarget.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    final caseId = firstText([textOf(j, const ['case_id']), textOf(p, const ['case_id'])]);
    final lawyerUserId = firstText([textOf(j, const ['lawyer_user_id']), textOf(p, const ['lawyer_user_id'])]);
    return ReviewTarget(
      id: textOf(j, const ['id', 'case_id']),
      caseId: caseId.isEmpty ? null : caseId,
      lawyerUserId: lawyerUserId.isEmpty ? null : lawyerUserId,
      lawyerName: textOf(j, const ['lawyer_name', 'lawyer', 'name', 'title']),
      service: firstText([
        textOf(j, const ['service', 'title', 'category', 'record_type']),
        textOf(p, const ['service']),
      ]),
      completedAt: dateOf(pick(j, const ['completed_at', 'created_at'])),
    );
  }
}
