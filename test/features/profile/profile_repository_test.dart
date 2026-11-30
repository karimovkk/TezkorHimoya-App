import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

import 'fake_api.dart';

void main() {
  late FakeApi api;
  late ProfileRepository repo;

  setUp(() {
    api = FakeApi(
      (method, path, body) => switch (path) {
        '/auth/sessions' => {
          'sessions': [
            {'id': 's1', 'device': 'Android', 'current': true},
          ],
        },
        '/reviews/pending' => [
          {'case_id': 'c1', 'lawyer_name': 'Jasur'},
        ],
        _ => <String, dynamic>{},
      },
    );
    repo = ProfileRepository(ProfileApi(api));
  });

  test('PUT /clients/me sends only given fields; avatar only when changed', () async {
    await repo.updateAccount(name: 'Ali', email: '');
    expect(api.calls.last.method, 'PUT');
    expect(api.calls.last.path, '/clients/me');
    expect(api.calls.last.body, {'name': 'Ali', 'email': ''});
    await repo.updateAccount(name: 'Ali', email: 'a@b.uz', avatarUrl: 'data:image/png;base64,AA==');
    expect(api.calls.last.body, {'name': 'Ali', 'email': 'a@b.uz', 'avatar_url': 'data:image/png;base64,AA=='});
  });

  test('POST /reviews omits blank comment and missing ids', () async {
    expect((await repo.pendingReviews()).single.caseId, 'c1');
    await repo.submitReview(caseId: 'c1', rating: 5, comment: '   ');
    expect(api.calls.last.path, '/reviews');
    expect(api.calls.last.body, {'case_id': 'c1', 'rating': 5});
    await repo.submitReview(lawyerUserId: 'u9', rating: 9, comment: ' Rahmat ');
    expect(api.calls.last.body, {'lawyer_user_id': 'u9', 'rating': 5, 'comment': 'Rahmat'});
  });

  test(
    '2FA bodies: start {}, verify {verification_id, code}, totp enable {setup_id, code}, DELETE /auth/2fa',
    () async {
      await repo.start2fa();
      expect(api.calls.last.path, '/auth/2fa/start');
      expect(api.calls.last.body, isEmpty);
      await repo.verify2fa('v1', '123456');
      expect(api.calls.last.body, {'verification_id': 'v1', 'code': '123456'});
      await repo.setupTotp();
      expect(api.calls.last.path, '/auth/2fa/totp/setup');
      await repo.enableTotp('ts1', '654321');
      expect(api.calls.last.path, '/auth/2fa/totp/enable');
      expect(api.calls.last.body, {'setup_id': 'ts1', 'code': '654321'});
      await repo.disable2fa();
      expect(api.calls.last.method, 'DELETE');
      expect(api.calls.last.path, '/auth/2fa');
    },
  );

  test('OTP channel change bodies', () async {
    await repo.startOtpDeliveryChange(OtpDeliveryMethod.telegramGateway, 'uz_latn');
    expect(api.calls.last.path, '/auth/otp-delivery/change/start');
    expect(api.calls.last.body, {'method': 'telegram_gateway', 'language': 'uz_latn'});
    await repo.verifyOtpDeliveryChange('v2', '111222');
    expect(api.calls.last.path, '/auth/otp-delivery/change/verify');
    expect(api.calls.last.body, {'verification_id': 'v2', 'code': '111222'});
  });

  test('sessions: list from sessions key, DELETE by id', () async {
    final s = await repo.sessions();
    expect(s.single.current, isTrue);
    await repo.revokeSession('s1');
    expect(api.calls.last.method, 'DELETE');
    expect(api.calls.last.path, '/auth/sessions/s1');
  });
}
