import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';

void main() {
  test('pending review row with top-level keys', () {
    final t = ReviewTarget.fromJson({
      'id': 'rv_1',
      'case_id': 'case_9',
      'lawyer_user_id': 'u_42',
      'lawyer_name': 'Jasur Rahimov',
      'service': 'Shartnoma ekspertizasi',
      'completed_at': '2026-11-01T12:00:00Z',
    });
    expect(t.id, 'rv_1');
    expect(t.caseId, 'case_9');
    expect(t.lawyerUserId, 'u_42');
    expect(t.lawyerName, 'Jasur Rahimov');
    expect(t.service, 'Shartnoma ekspertizasi');
    expect(t.completedAt, DateTime.utc(2026, 11, 1, 12));
  });

  test('payload fallbacks and id from case_id', () {
    final t = ReviewTarget.fromJson({
      'case_id': 'case_3',
      'name': 'Malika Tursunova a1b2c3d4',
      'record_type': 'document_request',
      'created_at': '2026-10-20T09:00:00Z',
      'payload': {'lawyer_user_id': 'u_7', 'service': 'ignored'},
    });
    expect(t.id, 'case_3');
    expect(t.caseId, 'case_3');
    expect(t.lawyerUserId, 'u_7');
    expect(t.lawyerName, 'Malika Tursunova a1b2c3d4');
    expect(t.lawyerDisplayName, 'Malika Tursunova');
    expect(t.service, 'document_request');
    expect(t.completedAt, DateTime.utc(2026, 10, 20, 9));
  });

  test('ids absent are null (not sent); nested lawyer object is not a name', () {
    final t = ReviewTarget.fromJson({
      'id': 'x',
      'lawyer': {'name': 'obj'},
      'title': 'Konsultatsiya',
      'payload': {'service': 'Maslahat'},
    });
    expect(t.caseId, isNull);
    expect(t.lawyerUserId, isNull);
    expect(t.lawyerName, 'Konsultatsiya');
    expect(t.service, 'Konsultatsiya');
  });
}
