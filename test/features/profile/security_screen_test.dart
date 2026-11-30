import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_screen.dart';

import '../../helpers/app_harness.dart';
import '../../../test_preview/fakes/app_lock_fakes.dart' show appLockTestOverrides;
import 'fake_api.dart';

/// Kirgan mijoz; `/auth/me` ning qayta o'qilishi [me] tugaguncha kutadi
/// (sekin mobil tarmoq).
class _SlowMeSession extends SessionController {
  final me = Completer<void>();

  @override
  SessionState build() => SessionState(
        status: AuthStatus.signedIn,
        user: AppUser.fromJson(const {'id': 'u1', 'role': 'client', 'two_factor_enabled': false}),
        policy: const RolePolicyState.off(),
      );

  @override
  Future<void> refreshUser() => me.future;
}

Object? _reply(String method, String path, Object? body) => switch ((method, path)) {
      ('POST', '/auth/2fa/start') => {'verification_id': 'tfa-1', 'expires_at': '2099-01-01T00:00:00Z'},
      ('POST', '/auth/2fa/totp/setup') => {'setup_id': 'ts-1', 'secret': 'JBSWY3DPEHPK3PXP'},
      _ => <String, dynamic>{},
    };

void main() {
  late FakeApi api;
  late _SlowMeSession session;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.4;
    addTearDown(tester.view.reset);
    api = FakeApi(_reply);
    await tester.pumpWidget(
      appHarness(
        const SecurityScreen(),
        overrides: [
          sessionProvider.overrideWith(() => session = _SlowMeSession()),
          profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(api))),
          ...appLockTestOverrides(),
        ],
      ),
    );
    await tester.pump();
  }

  /// Kod kiritiladi: to'lganda OtpField o'zi yuboradi, yubormasa "Tasdiqlash"
  /// bosiladi. Muvaffaqiyatda panel `/auth/me` kutilayotganda almashadi.
  Future<void> enterCodeAndVerify(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(Pinput), code);
    await tester.pump();
    final verify = find.widgetWithText(FilledButton, 'Tasdiqlash');
    if (verify.evaluate().isNotEmpty) await tester.tap(verify, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 750));
  }

  /// Davriy taymerli vidjetlar (OTP taymerlari) testdan keyin qolmasin.
  Future<void> unmount(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('one-time code: "2FA yoqildi" shows although /auth/me is still loading', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Bir martalik kod'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Sizga yuborilgan kod'), findsOneWidget);

    await enterCodeAndVerify(tester, '123456');
    expect(api.calls.where((c) => c.path == '/auth/2fa/verify'), hasLength(1));
    expect(find.text('Sizga yuborilgan kod'), findsNothing, reason: 'back to the 2FA status');
    expect(find.text('Yoqilgan'), findsOneWidget, reason: 'the new state is shown right away');
    expect(find.text('2FA yoqildi.'), findsOneWidget);

    session.me.complete();
    await tester.pump();
    await unmount(tester);
  });

  testWidgets('authenticator: "2FA yoqildi" shows although /auth/me is still loading', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Authenticator ilova'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Authenticator ilovasini ulash'), findsOneWidget);

    await enterCodeAndVerify(tester, '654321');
    expect(api.calls.last.path, '/auth/2fa/totp/enable');
    expect(find.text('Authenticator ilovasini ulash'), findsNothing);
    expect(find.text('Yoqilgan'), findsOneWidget);
    expect(find.text('2FA yoqildi.'), findsOneWidget);

    session.me.complete();
    await tester.pump();
    await unmount(tester);
  });
}
