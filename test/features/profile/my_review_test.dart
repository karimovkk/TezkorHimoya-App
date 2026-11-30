import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/my_review.dart';

void main() {
  test('my review with top-level keys', () {
    final r = MyReview.fromJson({
      'id': 'rev_1',
      'lawyer_name': 'Jasur Rahimov',
      'rating': 5,
      'comment': 'Juda tez yordam berdi',
      'created_at': '2026-11-02T15:00:00Z',
    });
    expect(r.id, 'rev_1');
    expect(r.lawyerName, 'Jasur Rahimov');
    expect(r.rating, 5);
    expect(r.comment, 'Juda tez yordam berdi');
    expect(r.createdAt, DateTime.utc(2026, 11, 2, 15));
  });

  test('fallbacks: lawyer, text, payload rating/comment, createdAt', () {
    final a = MyReview.fromJson({'id': 'rev_2', 'lawyer': 'Malika', 'text': 'Rahmat', 'rating': '4', 'createdAt': 1767225600});
    expect(a.lawyerName, 'Malika');
    expect(a.comment, 'Rahmat');
    expect(a.rating, 4);
    expect(a.createdAt, isNotNull);
    final b = MyReview.fromJson({'id': 'rev_3', 'title': 'Advokat', 'payload': {'rating': 3, 'comment': 'Yaxshi'}});
    expect(b.lawyerName, 'Advokat');
    expect(b.rating, 3);
    expect(b.comment, 'Yaxshi');
  });

  test('rating is clamped to 0..5', () {
    expect(MyReview.fromJson({'rating': 9}).rating, 5);
    expect(MyReview.fromJson({}).rating, 0);
  });
}
