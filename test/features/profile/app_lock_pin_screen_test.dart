import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/bio_labels.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart' show keepHyphenated;
import 'package:tezkor_himoya_app/features/profile/ui/app_lock_pin_screen.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'app_lock_test_app.dart';

late AppLocalizations l;

Finder _t(String s) => find.text(keepHyphenated(s));

Future<void> _open(WidgetTester tester, String mode) async {
  await tester.tap(find.text('open $mode'));
  await settle(tester);
  expect(find.byType(AppLockPinScreen), findsOneWidget);
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  group('create', () {
    testWidgets('a weak PIN is refused and the step stays', (tester) async {
      final app = LockTestApp();
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 1, 1, 1]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_t(l.securityPinWeak), findsOneWidget);
      await settle(tester);
      expect(_t(l.securityPinCreateTitle), findsOneWidget);
    });

    testWidgets('mismatch: message, then back to step 1 after 700 ms', (tester) async {
      final app = LockTestApp();
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester, const Duration(milliseconds: 800));
      expect(_t(l.securityPinRepeatTitle), findsOneWidget);
      await typePin(tester, [1, 3, 5, 8]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_t(l.securityPinMismatch), findsOneWidget);
      await settle(tester, const Duration(milliseconds: 1200));
      expect(_t(l.securityPinCreateTitle), findsOneWidget);
      expect(_t(l.securityPinMismatch), findsOneWidget, reason: 'stays until the next key');
    });

    testWidgets('success → Done with the Face ID offer → scan → back with true', (tester) async {
      final app = LockTestApp(bio: const BiometricSupport(BioKind.face, BioStatus.ready));
      final c = await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(c.read(appLockProvider).phase, AppLockPhase.open);
      expect(_t(l.securityPinDoneTitle), findsOneWidget);
      expect(_t(bioEnableCta(l, BioKind.face)), findsOneWidget);
      await tester.tap(_t(bioEnableCta(l, BioKind.face)));
      await settle(tester);
      expect(app.fakeBio.prompts, 1);
      expect(app.store.config!.settings.biometric, isTrue);
      expect(app.results, [true]);
    });

    testWidgets('the 4th dot stays filled for a moment before the next step', (tester) async {
      final app = LockTestApp();
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 3, 5, 7]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('PIN-kod: 4 / 4'), findsOneWidget, reason: 'all four dots are drawn');
      expect(_t(l.securityPinCreateTitle), findsOneWidget);
      await typePin(tester, [2]);
      await settle(tester, const Duration(milliseconds: 800));
      expect(_t(l.securityPinRepeatTitle), findsOneWidget);
      expect(find.bySemanticsLabel('PIN-kod: 0 / 4'), findsOneWidget, reason: 'the extra tap was ignored');
    });

    testWidgets('Done: no close button (the lock is already on); back returns true', (tester) async {
      final app = LockTestApp(bio: const BiometricSupport(BioKind.none, BioStatus.noHardware));
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [2, 4, 6, 9]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [2, 4, 6, 9]);
      await settle(tester);
      expect(_t(l.securityPinDoneTitle), findsOneWidget);
      expect(find.bySemanticsLabel(l.commonClose), findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(app.results, [true]);
    });

    testWidgets('Done after a trip to the background: the Face ID button asks the PIN, then prompts', (tester) async {
      final app = LockTestApp(bio: const BiometricSupport(BioKind.face, BioStatus.ready));
      final c = await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(_t(l.securityPinDoneTitle), findsOneWidget);
      // Bir lahza boshqa ilovaga ("Darhol" — qulflanadi), PIN-kod bilan qaytdi.
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(tester);
      expect(c.read(appLockProvider).phase, AppLockPhase.locked);
      await c.read(appLockProvider.notifier).submitPin(Uint8List.fromList(const [1, 3, 5, 7]));
      await settle(tester);
      expect(_t(l.securityPinDoneTitle), findsOneWidget);
      await tester.tap(_t(bioEnableCta(l, BioKind.face)));
      await settle(tester);
      expect(app.modes.last, 'verify', reason: 'the 2-minute permission ended on hide');
      expect(_t(l.securityBioEnableFailed), findsNothing);
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(app.fakeBio.prompts, 1);
      expect(app.store.config!.settings.biometric, isTrue);
      expect(app.results, [true]);
    });

    testWidgets('"Keyinroq" closes with true; without biometrics a single "Tayyor"', (tester) async {
      var app = LockTestApp(bio: const BiometricSupport(BioKind.touch, BioStatus.ready));
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [2, 4, 6, 9]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [2, 4, 6, 9]);
      await settle(tester);
      expect(_t(l.securityBioEnableTouch), findsOneWidget);
      await tester.tap(_t(l.securityLater));
      await settle(tester);
      expect(app.results, [true]);
      expect(app.store.config!.settings.biometric, isFalse);
      await tester.pumpWidget(const SizedBox());

      app = LockTestApp(bio: const BiometricSupport(BioKind.none, BioStatus.noHardware));
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [2, 4, 6, 9]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [2, 4, 6, 9]);
      await settle(tester);
      expect(_t(l.securityLater), findsNothing);
      await tester.tap(_t(l.commonDone));
      await settle(tester);
      expect(app.results, [true]);
    });

    testWidgets('hiding the app clears the digits and returns to step 1', (tester) async {
      final app = LockTestApp();
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [1, 3]);
      expect(find.bySemanticsLabel('PIN-kod: 2 / 4'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await settle(tester);
      expect(_t(l.securityPinCreateTitle), findsOneWidget);
      expect(find.bySemanticsLabel('PIN-kod: 0 / 4'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('back on step 2 returns to step 1 (route stays)', (tester) async {
      final app = LockTestApp();
      await app.pump(tester, location: '/pin/create');
      await _open(tester, 'create');
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester, const Duration(milliseconds: 800));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(AppLockPinScreen), findsOneWidget);
      expect(_t(l.securityPinCreateTitle), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(AppLockPinScreen), findsNothing);
      expect(app.results, [null]);
    });
  });

  group('change, off, verify', () {
    Future<LockTestApp> unlocked(WidgetTester tester, String mode, {LockAttempts? attempts}) async {
      final app = LockTestApp(config: fakeLockConfig(biometric: true), attempts: attempts);
      final c = await app.pump(tester, location: '/pin/$mode');
      c.read(appLockProvider);
      await settle(tester);
      expect(await c.read(appLockProvider.notifier).submitPin(Uint8List.fromList(const [1, 3, 5, 7])), isA<PinOk>());
      await settle(tester);
      await _open(tester, mode);
      return app;
    }

    testWidgets('change: a wrong current PIN counts; then new + repeat → changed', (tester) async {
      final app = await unlocked(tester, 'change');
      await typePin(tester, [9, 9, 9, 0]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_t(l.securityLockWrong), findsOneWidget);
      expect(app.store.attempts!.failed, 1);
      await settle(tester);
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(_t(l.securityPinNewTitle), findsOneWidget);
      await typePin(tester, [8, 6, 0, 3]);
      await settle(tester, const Duration(milliseconds: 800));
      await typePin(tester, [8, 6, 0, 3]);
      await settle(tester);
      expect(_t(l.securityPinChangedTitle), findsOneWidget);
      expect(app.store.config!.settings.biometric, isTrue, reason: 'biometrics kept');
      await tester.tap(_t(l.commonDone));
      await settle(tester);
      expect(app.results, [true]);
    });

    testWidgets('change: the dots and keys stay in place between steps (and the forgot link fades)', (tester) async {
      await unlocked(tester, 'change');
      Rect dots() => tester.getRect(find.bySemanticsLabel(RegExp(r'^PIN-kod: \d / 4$')));
      Rect key1() => tester.getRect(find.bySemanticsLabel('1'));
      final d0 = dots();
      final k0 = key1();
      expect(_t(l.securityLockForgot), findsOneWidget);
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(_t(l.securityPinNewTitle), findsOneWidget);
      expect(dots(), d0);
      expect(key1(), k0);
      expect(_t(l.securityLockForgot), findsNothing);
    });

    testWidgets('change: a cooldown is shown in place and the keypad waits', (tester) async {
      final clock = FakeClock();
      final app = LockTestApp(
        config: fakeLockConfig(),
        attempts: LockAttempts(uid: 'u1', failed: 4, at: clock.wall.millisecondsSinceEpoch),
      );
      final c = await app.pump(tester, location: '/pin/change');
      c.read(appLockProvider);
      await settle(tester);
      expect(await c.read(appLockProvider.notifier).submitPin(Uint8List.fromList(const [1, 3, 5, 7])), isA<PinOk>());
      await settle(tester);
      await _open(tester, 'change');
      // 4 marta xato bo'lgan edi, lekin ochilish nolladi — yana 5 marta xato.
      for (var i = 0; i < 5; i++) {
        await typePin(tester, [9, 9, 9, 0]);
        await settle(tester);
      }
      expect(find.text('00:30'), findsOneWidget);
      await typePin(tester, [1, 3, 5, 7]);
      expect(_t(l.securityPinCurrentTitle), findsOneWidget, reason: 'no progress during the wait');
    });

    testWidgets('off: the right PIN turns the lock off and returns true', (tester) async {
      final app = await unlocked(tester, 'off');
      final c = _container(tester);
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(app.results, [true]);
      expect(c.read(appLockProvider).phase, AppLockPhase.off);
    });

    testWidgets('verify: the right PIN returns true and opens sudo', (tester) async {
      final app = await unlocked(tester, 'verify');
      final c = _container(tester);
      await typePin(tester, [1, 3, 5, 7]);
      await settle(tester);
      expect(app.results, [true]);
      expect(c.read(appLockProvider.notifier).hasSudo, isTrue);
    });

    testWidgets('forgot → confirm signs out', (tester) async {
      final app = await unlocked(tester, 'verify');
      await tester.tap(_t(l.securityLockForgot));
      await settle(tester);
      await tester.tap(_t(l.securityForgotConfirm));
      await settle(tester);
      expect(app.session.signOuts, 1);
    });
  });

  group('sizes and languages (real fonts)', () {
    for (final size in const [Size(320, 568), Size(393, 852)]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
          testWidgets('${size.width.toInt()} ×$scale $lang', (tester) async {
            final app = LockTestApp();
            await app.pump(tester, location: '/pin/create', size: size, textScale: scale, lang: lang);
            await _open(tester, 'create');
            await typePin(tester, [1, 3, 5, 7]);
            await settle(tester, const Duration(milliseconds: 800));
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppLockPinScreen)));
