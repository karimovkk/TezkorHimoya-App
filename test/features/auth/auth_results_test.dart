import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';

void main() {
  group('AuthTokens.fromJson', () {
    test('access_token/refresh_token with a nested user', () {
      final t = AuthTokens.fromJson({
        'access_token': 'acc.jwt',
        'refresh_token': 'ref.jwt',
        'token_type': 'bearer',
        'user': {'id': 'u1', 'role': 'client', 'phone': '+998901234567'},
      });
      expect(t.hasAccess, isTrue);
      expect(t.accessToken, 'acc.jwt');
      expect(t.refreshToken, 'ref.jwt');
      expect(t.user['id'], 'u1');
      expect(t.toString(), isNot(contains('acc.jwt')));
    });

    test('token/refreshToken fallbacks; user at the top level without the tokens', () {
      final t = AuthTokens.fromJson({
        'token': 'a',
        'refreshToken': 'r',
        'id': 'u2',
        'role': 'yurist',
        'account_status': 'pending',
      });
      expect(t.accessToken, 'a');
      expect(t.refreshToken, 'r');
      expect(t.user, {'id': 'u2', 'role': 'yurist', 'account_status': 'pending'});
    });

    test('missing refresh token is empty', () {
      final t = AuthTokens.fromJson({'access_token': 'a', 'user': {'id': 'u'}});
      expect(t.refreshToken, '');
    });
  });

  group('LoginResult.fromJson', () {
    test('tokens → signed in', () {
      final r = LoginResult.fromJson({'access_token': 'a', 'refresh_token': 'r', 'user': {'id': 'u'}});
      expect(r, isA<LoginSignedIn>());
    });

    test('200 without token and two_factor_required → challenge', () {
      final r = LoginResult.fromJson({
        'two_factor_required': true,
        'method': 'sms',
        'verification_id': 'v1',
        'phone': '+998901234567',
      });
      expect(r, isA<LoginChallenged>());
      expect((r as LoginChallenged).challenge.verificationId, 'v1');
    });
  });

  group('RegisterVerifyResult.fromJson', () {
    test('tokens → signed in (seller comes back pending)', () {
      final r = RegisterVerifyResult.fromJson({
        'access_token': 'a',
        'refresh_token': 'r',
        'user': {'id': 'u', 'role': 'advokat', 'account_status': 'pending'},
      });
      expect(r, isA<RegisterSignedIn>());
      expect((r as RegisterSignedIn).tokens.user['account_status'], 'pending');
    });

    test('two_factor_required without token (top level or in detail) → login required', () {
      final a = RegisterVerifyResult.fromJson({'two_factor_required': true, 'message': 'Login qiling'});
      expect(a, isA<RegisterLoginRequired>());
      expect((a as RegisterLoginRequired).message, 'Login qiling');
      final b = RegisterVerifyResult.fromJson({'detail': {'two_factor_required': true}});
      expect(b, isA<RegisterLoginRequired>());
    });

    test('legacy no-token answer → pending with default status', () {
      final r = RegisterVerifyResult.fromJson({
        'request_id': 'req-1',
        'role': 'advokat',
        'message': "Ro'yxatdan o'tish so'rovi adminga yuborildi",
      });
      expect(r, isA<RegisterPending>());
      final p = r as RegisterPending;
      expect(p.requestId, 'req-1');
      expect(p.status, 'pending');
      expect(p.role, 'advokat');
      expect(p.message, "Ro'yxatdan o'tish so'rovi adminga yuborildi");
      final q = RegisterVerifyResult.fromJson({'request_id': 'req-2', 'status': 'review'}) as RegisterPending;
      expect(q.status, 'review');
    });

    test('a machine code in message is dropped (the screen shows its own text)', () {
      final p = RegisterVerifyResult.fromJson({'request_id': 'r', 'message': 'registration_pending_review'});
      expect((p as RegisterPending).message, '');
      final l = RegisterVerifyResult.fromJson({'two_factor_required': true, 'message': 'two_factor_required'});
      expect((l as RegisterLoginRequired).message, '');
    });
  });
}
