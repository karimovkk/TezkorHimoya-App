import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/reset_code_check.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';
import 'package:tezkor_himoya_app/features/auth/logic/password_reset_controller.dart';

import 'auth_fakes.dart';

/// Tayyor holatdan boshlanadi (masalan qayta yuborish kutishi tugagan kod).
class _Preset extends PasswordResetController {
  _Preset(this.preset);
  final PasswordResetState preset;

  @override
  PasswordResetState build() => preset;
}

void main() {
  late FakeAuthRepository repo;
  late FakeSession session;
  late ProviderContainer container;

  void boot([PasswordResetState? preset]) {
    session = FakeSession();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(() => session),
        if (preset != null) passwordResetControllerProvider.overrideWith(() => _Preset(preset)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(passwordResetControllerProvider, (_, _) {});
  }

  PasswordResetController ctrl() => container.read(passwordResetControllerProvider.notifier);
  PasswordResetState state() => container.read(passwordResetControllerProvider);

  OtpChallenge issued(String id, String phone) => OtpChallenge.fromJson({'verification_id': id, 'phone': phone});
  ApiError tooMany(int sec) => ApiError.fromResponse(429, {'detail': 'Kuting', 'retry_after': sec});

  setUp(() => repo = FakeAuthRepository());

  test('a code is issued for the number and opens the code step', () async {
    boot();
    repo.forgots.add(issued('vA', '+998901234567'));
    expect(await ctrl().requestCode('90 123 45 67'), isNull);
    expect(state().requested, isTrue);
    expect(state().verificationId, 'vA');
    expect(state().phone, '+998901234567');
    expect(repo.calls, ['forgot +998901234567']);
  });

  test('a 429 for another number starts clean: the previous number\'s code is not reused', () async {
    boot();
    repo.forgots.add(issued('vA', '+998901234567'));
    await ctrl().requestCode('90 123 45 67');

    repo.forgots.add(tooMany(45));
    final f = await ctrl().requestCode('91 765 43 21');
    expect(f?.kind, AuthFeedbackKind.rateLimited);
    final s = state();
    expect(s.phone, '+998917654321');
    expect(s.requested, isFalse);
    expect(s.verificationId, isNull);
    expect(s.clock.expiresAt, isNull);
    expect(s.clock.resendIn(DateTime.now()), inInclusiveRange(44, 45));
    expect(s.busy, isFalse);
    // Kod bosqichi hech narsa yubormaydi (ID yo'q).
    expect(await ctrl().reset(code: '123456', password: 'new-secret-1'), isNull);
    expect(repo.calls, ['forgot +998901234567', 'forgot +998917654321']);
  });

  test('a 429 for the same number keeps its code and only starts the wait', () async {
    final now = DateTime.now();
    boot(
      PasswordResetState(
        phone: '+998901234567',
        verificationId: 'vA',
        clock: OtpClock(expiresAt: now.subtract(const Duration(seconds: 1))),
      ),
    );
    repo.forgots.add(tooMany(30));
    final f = await ctrl().requestCode('90 123 45 67');
    expect(f?.kind, AuthFeedbackKind.rateLimited);
    expect(state().verificationId, 'vA');
    expect(state().clock.resendIn(DateTime.now()), inInclusiveRange(29, 30));
    expect(state().busy, isFalse);
  });

  test('reset with tokens in the answer: completeSignIn opens the session (once)', () async {
    boot();
    repo.forgots.add(issued('r1', '+998901234567'));
    await ctrl().requestCode('901234567');
    repo.resets.add(tokens('t-reset'));
    expect(await ctrl().reset(code: '123456', password: 'new-secret-1'), isNull);
    expect(state().done, isTrue);
    expect(session.signIns, isEmpty);
    expect(await ctrl().completeSignIn(), isTrue);
    expect(session.signIns, ['t-reset']);
    expect(await ctrl().completeSignIn(), isFalse);
  });

  test('reset without tokens: completeSignIn leaves the sign-in to the screen', () async {
    boot();
    repo.forgots.add(issued('r1', '+998901234567'));
    await ctrl().requestCode('901234567');
    repo.resets.add(null);
    await ctrl().reset(code: '123456', password: 'new-secret-1');
    expect(state().done, isTrue);
    expect(await ctrl().completeSignIn(), isFalse);
    expect(session.signIns, isEmpty);
  });

  group('code check at the code step (POST /auth/password/verify, 2026-11-23)', () {
    ResetCodeCheck ok([String token = 'rt-1', DateTime? until]) =>
        ResetCodeCheck.fromJson({'valid': true, 'reset_token': token, 'expires_at': ?until?.toUtc().toIso8601String()});

    Future<void> issue() async {
      repo.forgots.add(issued('r1', '+998901234567'));
      await ctrl().requestCode('901234567');
    }

    test('a right code gives a reset token; the reset sends the token, not the code', () async {
      boot();
      await issue();
      repo.codeChecks.add(ok());
      expect(await ctrl().verifyCode('123456'), isNull);
      expect(state().codeVerified, isTrue);
      expect(repo.codeCheckCalls, ['check r1 123456']);
      // Ruxsat log'ga chiqmaydi.
      expect(state().toString(), isNot(contains('rt-1')));
      expect(ok().toString(), isNot(contains('rt-1')));

      // Orqaga qaytib, kodni o'zgartirmay yana "Davom etish" — qayta so'ralmaydi.
      expect(await ctrl().verifyCode('123456'), isNull);
      expect(repo.codeCheckCalls, hasLength(1));

      repo.resets.add(null);
      expect(await ctrl().reset(code: '123456', password: 'new-secret-1'), isNull);
      expect(state().done, isTrue);
      expect(repo.resetTokens, ['rt-1']);
    });

    test('a wrong code stays on the code step and clears it', () async {
      boot();
      await issue();
      repo.codeChecks.add(ApiError.fromResponse(400, {'detail': "Kod noto'g'ri"}));
      final f = await ctrl().verifyCode('111111');
      expect(f?.kind, AuthFeedbackKind.wrongCode);
      expect(f?.clearCode, isTrue);
      expect(state().codeVerified, isFalse);
      expect(state().busy, isFalse);
      expect(repo.calls, ['forgot +998901234567'], reason: 'no reset is sent');
    });

    test('valid:false in a 200 answer is a wrong code too', () async {
      boot();
      await issue();
      repo.codeChecks.add(ResetCodeCheck.fromJson(const {'valid': false}));
      expect((await ctrl().verifyCode('111111'))?.kind, AuthFeedbackKind.wrongCode);
      expect(state().codeVerified, isFalse);
    });

    test('an expired code (410) expires the clock', () async {
      boot();
      await issue();
      repo.codeChecks.add(ApiError.fromResponse(410, {'detail': 'Kod muddati tugagan'}));
      expect((await ctrl().verifyCode('111111'))?.kind, AuthFeedbackKind.codeExpired);
      expect(state().clock.isExpired(DateTime.now()), isTrue);
    });

    test('429 blocks the code', () async {
      boot();
      await issue();
      repo.codeChecks.add(tooMany(900));
      expect((await ctrl().verifyCode('111111'))?.kind, AuthFeedbackKind.rateLimited);
      expect(state().clock.blockedIn(DateTime.now()), greaterThan(0));
    });

    test('offline keeps the typed code', () async {
      boot();
      await issue();
      repo.codeChecks.add(ApiError.network());
      final f = await ctrl().verifyCode('123456');
      expect(f?.kind, AuthFeedbackKind.offline);
      expect(f?.clearCode, isFalse);
    });

    test('an old backend without the route (404) falls back to checking the code at reset', () async {
      boot();
      await issue();
      expect(await ctrl().verifyCode('123456'), isNull);
      expect(state().codeVerified, isTrue);
      expect(state().resetToken, isNull);
      repo.resets.add(null);
      await ctrl().reset(code: '123456', password: 'new-secret-1');
      expect(repo.resetTokens, [null]);
      expect(repo.calls.last, 'reset r1 123456');
    });

    test('changing the code drops the token; an expired token falls back to the code', () async {
      boot();
      await issue();
      repo.codeChecks.add(ok());
      await ctrl().verifyCode('123456');
      ctrl().codeChanged();
      expect(state().codeVerified, isFalse);
      expect(state().resetToken, isNull);

      repo.codeChecks.add(ok('rt-old', DateTime.now().subtract(const Duration(seconds: 1))));
      await ctrl().verifyCode('123456');
      repo.resets.add(null);
      await ctrl().reset(code: '123456', password: 'new-secret-1');
      expect(repo.resetTokens, [null], reason: 'an expired token is not sent');
    });

    test('a rejected reset with a token drops the token, so the code is checked again', () async {
      boot();
      await issue();
      repo.codeChecks.add(ok());
      await ctrl().verifyCode('123456');
      repo.resets.add(ApiError.fromResponse(400, {'detail': "Kod noto'g'ri"}));
      final f = await ctrl().reset(code: '123456', password: 'new-secret-1');
      expect(f?.kind, AuthFeedbackKind.wrongCode);
      expect(state().codeVerified, isFalse);
      expect(state().resetToken, isNull);
    });
  });
}
