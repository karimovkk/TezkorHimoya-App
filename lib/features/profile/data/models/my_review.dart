import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/model_helpers.dart';

/// Mijoz qoldirgan sharh: `GET /reviews/me` elementi.
///
/// Web: `listMyReviews` (`law/lib/services/backend.ts`).
class MyReview {
  const MyReview({
    required this.id,
    required this.lawyerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String lawyerName;

  /// 0..5.
  final int rating;
  final String comment;
  final DateTime? createdAt;

  /// Ism oxiridagi texnik ID'siz.
  String get lawyerDisplayName => personName(lawyerName);

  factory MyReview.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    return MyReview(
      id: textOf(j, const ['id']),
      lawyerName: textOf(j, const ['lawyer_name', 'lawyer', 'name', 'title']),
      rating: intOf(j['rating'] ?? p['rating']).clamp(0, 5),
      comment: firstText([textOf(j, const ['comment', 'text']), textOf(p, const ['comment'])]),
      createdAt: dateOf(pick(j, const ['created_at', 'createdAt'])),
    );
  }
}
