import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/login_controller.dart';

import 'auth_fakes.dart';

void main() {
  late FakeAuthRepository repo;
  late FakeSession session;
  late ProviderContainer container;

  LoginController ctrl() => container.read(loginControllerProvider.notifier);
  LoginState state() => container.read(loginControllerProvider);

  LoginResult challenged(String id, {String method = 'sms'}) => LoginChallenged(
        TwoFactorChallenge.fromJson({
          'detail': {'method': method, 'verification_id': id, 'phone': '+998901234567'},
        }),
      );

  setUp(() {
    repo = FakeAuthRepository();
    session = FakeSession();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(() => session),
      ],
      retry: (_, _) => null,
    );
    // autoDispose provider ekranlar ochiq paytdagidek tirik tursin.
    container.listen(loginControllerProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  test('tokens → session.signIn with the E.164 phone', () async {
    repo.logins.add(LoginSignedIn(tokens('t1')));
    final f = await ctrl().submit(phone: '90 123 45 67', password: 'secret');
    expect(f, isNull);
    expect(repo.calls, ['login +998901234567 secret']);
    expect(session.signIns, ['t1']);
  });

  test('wrong credentials: local pause from the 3rd miss in a row', () async {
    for (var i = 0; i < 3; i++) {
      repo.logins.add(ApiError.fromResponse(401, {'detail': "Phone yoki password noto'g'ri"}));
    }
    final a = await ctrl().submit(phone: '901234567', password: 'x');
    expect(a?.kind, AuthFeedbackKind.wrongCredentials);
    expect(state().lockLeft(DateTime.now()), 0);
    await ctrl().submit(phone: '901234567', password: 'x');
    expect(state().lockLeft(DateTime.now()), 0);
    await ctrl().submit(phone: '901234567', password: 'x');
    expect(state().wrongRun, 3);
    expect(state().lockLeft(DateTime.now()), inInclusiveRange(4, 5));
    // Pauza paytida so'rov yuborilmaydi.
    expect(await ctrl().submit(phone: '901234567', password: 'x'), isNull);
    expect(repo.calls.length, 3);
  });

  test('429 locks the form for retryAfter; 503 is a channel error', () async {
    repo.logins.add(ApiError.fromResponse(429, {'detail': 'Urinishlar limiti tugadi', 'retry_after': 30}));
    final f = await ctrl().submit(phone: '901234567', password: 'x');
    expect(f?.kind, AuthFeedbackKind.rateLimited);
    expect(f?.serverText, 'Urinishlar limiti tugadi');
    expect(state().lockLeft(DateTime.now()), inInclusiveRange(29, 30));

    final c2 = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo), sessionProvider.overrideWith(FakeSession.new)],
    );
    addTearDown(c2.dispose);
    c2.listen(loginControllerProvider, (_, _) {});
    repo.logins.add(ApiError.fromResponse(503, {'detail': 'Telegram ulanmagan'}));
    final g = await c2.read(loginControllerProvider.notifier).submit(phone: '901234567', password: 'x');
    expect(g?.kind, AuthFeedbackKind.channelUnavailable);
  });

  test('428 opens a challenge; resend logs in again with the same credentials', () async {
    repo.logins.add(LoginChallenged(TwoFactorChallenge.fromJson(ApiError.fromResponse(428, {
      'detail': {'code': 'two_factor_required', 'method': 'sms', 'verification_id': 'v1', 'phone': '+998901234567'},
    }).data)));
    expect(await ctrl().submit(phone: '901234567', password: 'pw'), isNull);
    expect(state().challenge?.verificationId, 'v1');
    expect(state().clock.resendIn(DateTime.now()), inInclusiveRange(59, 60));
    expect(state().clock.expiresIn(DateTime.now()), inInclusiveRange(119, 120));

    // Kutish tugamaguncha qayta so'ralmaydi.
    expect(await ctrl().resendCode(), isNull);
    expect(repo.calls.length, 1);
  });

  test('a challenge without verification_id stays on the form with the server words', () async {
    repo.logins.add(LoginChallenged(TwoFactorChallenge.fromJson({
      'detail': {'method': 'sms', 'message': 'Kodni yuborib bo\'lmadi'},
    })));
    final f = await ctrl().submit(phone: '901234567', password: 'pw');
    expect(f?.kind, AuthFeedbackKind.noChallenge);
    expect(f?.serverText, "Kodni yuborib bo'lmadi");
    expect(state().challenge, isNull);
  });

  test('a bare 428 code without verification_id never reaches the screen as text', () async {
    repo.logins.add(LoginChallenged(
      TwoFactorChallenge.fromJson(ApiError.fromResponse(428, {'detail': 'two_factor_required'}).data),
    ));
    final f = await ctrl().submit(phone: '901234567', password: 'pw');
    expect(f?.kind, AuthFeedbackKind.noChallenge);
    // Ekran o'z matnini (authTwoFaStartError) ko'rsatadi.
    expect(f?.serverText, '');
  });

  test('wrong code, lock and expiry on the 2FA step', () async {
    repo.logins.add(challenged('v1'));
    await ctrl().submit(phone: '901234567', password: 'pw');

    repo.twoFactor.add(ApiError.fromResponse(400, {'detail': "Tasdiqlash kodi noto'g'ri"}));
    final wrong = await ctrl().verifyCode('111111');
    expect(wrong?.kind, AuthFeedbackKind.wrongCode);
    expect(wrong?.clearCode, isTrue);

    repo.twoFactor.add(ApiError.fromResponse(0, null));
    final offline = await ctrl().verifyCode('222222');
    expect(offline?.kind, AuthFeedbackKind.offline);
    expect(offline?.clearCode, isFalse);

    repo.twoFactor.add(ApiError.fromResponse(429, {'detail': "Kod 3 marta noto'g'ri kiritildi", 'retry_after': 900}));
    final locked = await ctrl().verifyCode('333333');
    expect(locked?.kind, AuthFeedbackKind.rateLimited);
    expect(state().clock.blockedIn(DateTime.now()), inInclusiveRange(899, 900));
    // Blok paytida kod yuborilmaydi.
    expect(await ctrl().verifyCode('444444'), isNull);
    expect(repo.calls.where((c) => c.startsWith('2fa')).length, 3);
  });

  test('410 expires the code and drops the verification id', () async {
    repo.logins.add(challenged('v1'));
    await ctrl().submit(phone: '901234567', password: 'pw');
    repo.twoFactor.add(ApiError.fromResponse(410, {'detail': 'Tasdiqlash kodi muddati tugagan'}));
    final f = await ctrl().verifyCode('123456');
    expect(f?.kind, AuthFeedbackKind.codeExpired);
    expect(state().clock.isExpired(DateTime.now()), isTrue);
    expect(state().challenge?.verificationId, '');
  });

  test('TOTP challenge has no timer and an expired one asks to sign in again', () async {
    repo.logins.add(challenged('t1', method: 'totp'));
    await ctrl().submit(phone: '901234567', password: 'pw');
    expect(state().challenge?.isTotp, isTrue);
    expect(state().clock.expiresAt, isNull);
    expect(await ctrl().resendCode(), isNull);
    repo.twoFactor.add(ApiError.fromResponse(410, {'detail': 'expired'}));
    final f = await ctrl().verifyCode('123456');
    expect(f?.kind, AuthFeedbackKind.totpExpired);
    expect(state().totpExpired, isTrue);
  });

  test('correct code signs in', () async {
    repo.logins.add(challenged('v1'));
    await ctrl().submit(phone: '901234567', password: 'pw');
    repo.twoFactor.add(tokens('t-2fa'));
    expect(await ctrl().verifyCode('123456'), isNull);
    expect(repo.calls.last, '2fa v1 123456');
    expect(session.signIns, ['t-2fa']);
  });

  test('a challenge left via Back reopens for the same phone and password without a new code', () async {
    repo.logins.add(challenged('v1'));
    await ctrl().submit(phone: '901234567', password: 'pw');
    ctrl().leaveChallenge(park: true);
    expect(state().challenge, isNull);
    expect(await ctrl().submit(phone: '+998 90 123 45 67', password: 'pw'), isNull);
    expect(state().challenge?.verificationId, 'v1');
    expect(repo.calls.length, 1);

    // Boshqa parol bilan — yangi kirish.
    ctrl().leaveChallenge(park: true);
    repo.logins.add(challenged('v2'));
    await ctrl().submit(phone: '901234567', password: 'other');
    expect(state().challenge?.verificationId, 'v2');
    expect(repo.calls.length, 2);
  });
}
