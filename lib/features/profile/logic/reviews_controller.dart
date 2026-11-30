import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/my_review.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// Baholanmagan ishlar va qoldirilgan sharhlar.
class ReviewsData {
  const ReviewsData({required this.pending, required this.mine});

  final List<ReviewTarget> pending;
  final List<MyReview> mine;

  bool get isEmpty => pending.isEmpty && mine.isEmpty;
}

/// `GET /reviews/pending` + `GET /reviews/me` (parallel).
final reviewsProvider = AsyncNotifierProvider.autoDispose<ReviewsController, ReviewsData>(ReviewsController.new);

class ReviewsController extends AsyncNotifier<ReviewsData> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  Future<ReviewsData> build() async {
    final r = await Future.wait<Object>([_repo.pendingReviews(), _repo.myReviews()]);
    return ReviewsData(pending: r[0] as List<ReviewTarget>, mine: r[1] as List<MyReview>);
  }

  /// `POST /reviews` (1-5 yulduz, bo'sh izoh yuborilmaydi), keyin ikkala
  /// ro'yxat qayta o'qiladi. Xato bo'lsa [ApiError] tashlanadi.
  Future<void> submit(ReviewTarget target, {required int rating, String comment = ''}) async {
    await _repo.submitReview(
      caseId: target.caseId,
      lawyerUserId: target.lawyerUserId,
      rating: rating,
      comment: comment,
    );
    if (ref.mounted) ref.invalidateSelf();
  }
}
