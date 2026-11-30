import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';
import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_controller.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_status.dart';

import 'fake_api.dart';

/// Tarmoqsiz sessiya: `/auth/me` qayta o'qilishini sanaydi. [me] — uning
/// javobi: null — foydalanuvchi o'zgarmaydi, xato — o'qib bo'lmadi.
class _CountingSession extends SessionController {
  int refreshes = 0;
  Future<Map<String, dynamic>?> Function() me = () async => null;

  @override
  SessionState build() => SessionState(
        status: AuthStatus.signedIn,
        user: AppUser.fromJson(const {'id': 'u1', 'role': 'client'}),
        policy: const RolePolicyState.off(),
      );

  @override
  Future<void> refreshUser() async {
    refreshes++;
    final j = await me();
    if (j != null) setUser(j);
  }

  void setUser(Map<String, dynamic> j) => state = state.copyWith(user: AppUser.fromJson(j));
}

void main() {
  late Object? Function(String method, String path) replyFor;
  late FakeApi api;
  late ProviderContainer c;

  setUp(() {
    replyFor = (method, path) => switch ((method, path)) {
          ('POST', '/auth/2fa/start') => {'verification_id': 'tfa-1', 'expires_at': '2099-01-01T00:00:00Z'},
          ('POST', '/auth/2fa/totp/setup') => {'setup_id': 'ts-1', 'secret': 'JBSWY3DPEHPK3PXP'},
          _ => const <String, dynamic>{},
        };
    api = FakeApi((method, path, body) {
      final r = replyFor(method, path);
      if (r is ApiError) throw r;
      return r;
    });
    c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(_CountingSession.new),
        profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(api))),
      ],
    );
  });

  tearDown(() => c.dispose());

  _CountingSession session() => c.read(sessionProvider.notifier) as _CountingSession;

  test('one-time code: start {} → verify {verification_id, code} → /auth/me re-read', () async {
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    expect(await ctrl.startCode(), isA<FlowDone>());
    expect(c.read(twoFactorProvider).stage, TwoFactorStage.code);
    expect(await ctrl.verifyCode('123456'), isA<FlowDone>());
    expect(api.calls.last.body, {'verification_id': 'tfa-1', 'code': '123456'});
    expect(session().refreshes, 1);
    expect(c.read(twoFactorProvider).stage, TwoFactorStage.idle);
    sub.close();
  });

  test('the session is refreshed even when the screen closed while verifying', () async {
    final verify = Completer<Object?>();
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    await ctrl.startCode();
    replyFor = (method, path) => path == '/auth/2fa/verify' ? verify.future : null;
    final pending = ctrl.verifyCode('123456');
    sub.close();
    await c.pump();
    expect(c.read(twoFactorProvider.exists), isFalse, reason: 'the screen (and its controller) is gone');
    verify.complete(const <String, dynamic>{});
    expect(await pending, isA<FlowDone>());
    expect(session().refreshes, 1);
  });

  test('wrong code stays on the field; 429 blocks further tries', () async {
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    await ctrl.startCode();

    replyFor = (method, path) => ApiError.fromResponse(400, {'detail': "Kod noto'g'ri"});
    expect(await ctrl.verifyCode('111111'), isA<FlowQuiet>());
    expect(c.read(twoFactorProvider).codeIssue!.kind, CodeIssueKind.verifyFailed);

    replyFor = (method, path) => ApiError.fromResponse(429, {'detail': 'Urinishlar limiti tugadi'});
    expect(await ctrl.verifyCode('222222'), isA<FlowQuiet>());
    expect(c.read(twoFactorProvider).blockedAt(DateTime.now()), isTrue);
    expect(await ctrl.verifyCode('333333'), isA<FlowQuiet>());
    expect(api.calls.where((x) => x.path == '/auth/2fa/verify'), hasLength(2), reason: 'blocked: not sent');
    expect(await ctrl.resendCode(), isA<FlowQuiet>(), reason: '60 s resend cooldown after the code was sent');
    expect(session().refreshes, 0);
    sub.close();
  });

  test('410 means the code expired: no more tries until a new code', () async {
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    await ctrl.startCode();
    replyFor = (method, path) => ApiError(410);
    expect(await ctrl.verifyCode('123456'), isA<FlowQuiet>());
    expect(c.read(twoFactorProvider).expiredAt(DateTime.now()), isTrue);
    expect(c.read(twoFactorProvider).codeIssue, isNull, reason: 'expiry is not a wrong code');
    expect(await ctrl.verifyCode('123456'), isA<FlowQuiet>());
    expect(api.calls.where((x) => x.path == '/auth/2fa/verify'), hasLength(1));
    sub.close();
  });

  test('TOTP: setup {} → enable {setup_id, code}', () async {
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    expect(await ctrl.startTotp(), isA<FlowDone>());
    expect(c.read(twoFactorProvider).totp!.secret, 'JBSWY3DPEHPK3PXP');
    expect(await ctrl.verifyTotp('654321'), isA<FlowDone>());
    expect(api.calls.last.path, '/auth/2fa/totp/enable');
    expect(api.calls.last.body, {'setup_id': 'ts-1', 'code': '654321'});
    expect(session().refreshes, 1);
    sub.close();
  });

  test('a late /auth/me reply keeps an authenticator setup started meanwhile', () async {
    final me = Completer<Map<String, dynamic>?>();
    session().me = () => me.future;
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    await ctrl.startCode();
    expect(await ctrl.verifyCode('123456'), isA<FlowDone>(), reason: 'the result does not wait for /auth/me');
    expect(c.read(twoFactorProvider).stage, TwoFactorStage.idle);
    expect(c.read(twoFactorStatusProvider), (enabled: true, method: 'otp'), reason: 'shown right away');

    expect(await ctrl.startTotp(), isA<FlowDone>(), reason: 'the idle panel is usable while /auth/me loads');
    me.complete({'id': 'u1', 'role': 'client', 'two_factor_enabled': true, 'two_factor_method': 'telegram'});
    await pumpEventQueue();
    final st = c.read(twoFactorProvider);
    expect(st.stage, TwoFactorStage.totp, reason: 'the setup being scanned is not discarded');
    expect(st.totp!.setupId, 'ts-1');
    expect(c.read(twoFactorStatusProvider), (enabled: true, method: 'telegram'), reason: 'server value once read');
    sub.close();
  });

  test('if /auth/me fails, the new state outlives the screen until /auth/me answers', () async {
    session().me = () async => throw ApiError.network();
    final sub = c.listen(twoFactorProvider, (_, _) {});
    final ctrl = c.read(twoFactorProvider.notifier);
    await ctrl.startTotp();
    expect(await ctrl.verifyTotp('654321'), isA<FlowDone>());
    await pumpEventQueue();
    sub.close();
    await c.pump();
    expect(c.read(twoFactorProvider.exists), isFalse, reason: 'the Security screen is closed');
    expect(c.read(sessionProvider).user!.twoFactorEnabled, isTrue,
        reason: '/auth/me was not re-read, so the session user is patched locally (web does the same)');
    expect(c.read(twoFactorStatusProvider), (enabled: true, method: 'totp'), reason: 'the profile tab shows 2FA on');

    // Keyingi muvaffaqiyatli `/auth/me` (masalan, profilni tortib yangilash) — server qiymati.
    session().me = () async => {'id': 'u1', 'role': 'client', 'two_factor_enabled': false};
    await session().refreshUser();
    expect(c.read(twoFactorPatchProvider), isNull);
    expect(c.read(twoFactorStatusProvider), (enabled: false, method: ''));
  });

  test('disable: 2FA shows as off right away; /auth/me is re-read in the background', () async {
    session().setUser({'id': 'u1', 'role': 'client', 'two_factor_enabled': true, 'two_factor_method': 'totp'});
    final me = Completer<Map<String, dynamic>?>();
    session().me = () => me.future;
    final sub = c.listen(twoFactorProvider, (_, _) {});
    expect(c.read(twoFactorStatusProvider), (enabled: true, method: 'totp'));
    expect(await c.read(twoFactorProvider.notifier).disable(), isA<FlowDone>());
    expect(api.calls.last.method, 'DELETE');
    expect(session().refreshes, 1);
    expect(c.read(twoFactorStatusProvider), (enabled: false, method: ''));
    me.complete(null);
    sub.close();
  });

  test('disable: 403 means 2FA is mandatory for the role', () async {
    final sub = c.listen(twoFactorProvider, (_, _) {});
    replyFor = (method, path) => ApiError(403);
    final r = await c.read(twoFactorProvider.notifier).disable();
    expect((r as FlowToast).issue.kind, CodeIssueKind.mandatory);
    expect(api.calls.last.method, 'DELETE');
    expect(api.calls.last.path, '/auth/2fa');
    expect(session().refreshes, 0);
    sub.close();
  });
}
