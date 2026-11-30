import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart' show keepHyphenated;
import 'package:tezkor_himoya_app/features/profile/ui/app_lock_pin_screen.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'app_lock_test_app.dart';

late AppLocalizations l;

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  testWidgets('off: one row; tapping it opens PIN creation; after success the rows appear', (tester) async {
    final app = LockTestApp();
    await app.pump(tester);
    expect(find.text(keepHyphenated(l.securityPinSwitch)), findsOneWidget);
    expect(find.text(keepHyphenated(l.securityAutoLock)), findsNothing);
    expect(find.text(keepHyphenated(l.securityStoredNote)), findsNothing);
    await tester.tap(find.text(keepHyphenated(l.securityPinSwitch)));
    await settle(tester);
    expect(app.modes, ['create']);
    expect(find.byType(AppLockPinScreen), findsOneWidget);
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester, const Duration(milliseconds: 900));
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester);
    await tester.tap(find.text(keepHyphenated(l.securityLater)));
    await settle(tester);
    expect(find.byType(AppLockPinScreen), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
    expect(find.text(keepHyphenated(l.securityBioRowFace)), findsOneWidget);
    expect(find.text(keepHyphenated(l.securityAutoLock)), findsOneWidget);
    expect(find.text(keepHyphenated(l.securityChangePin)), findsOneWidget);
    expect(find.text(keepHyphenated(l.securityStoredNote)), findsOneWidget);
  });

  testWidgets('the rows animate only after the PIN page has finished closing (M17)', (tester) async {
    final app = LockTestApp();
    await app.pump(tester);
    await tester.tap(find.text(keepHyphenated(l.securityPinSwitch)));
    await settle(tester);
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester, const Duration(milliseconds: 900));
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester);
    await tester.tap(find.text(keepHyphenated(l.securityLater)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Sahifa hali sirpanib yopilmoqda — almashtirgich va qatorlar kutadi.
    expect(find.byType(AppLockPinScreen), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
    expect(find.text(keepHyphenated(l.securityAutoLock)), findsNothing);
    await settle(tester);
    expect(find.byType(AppLockPinScreen), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
    expect(find.text(keepHyphenated(l.securityAutoLock)), findsOneWidget);
  });

  testWidgets('biometric row by status', (tester) async {
    Future<void> check(BioStatus status, {required bool row, String? subtitle, bool settings = false}) async {
      final app = LockTestApp(config: fakeLockConfig(), bio: BiometricSupport(BioKind.face, status));
      await app.pump(tester);
      expect(find.text(keepHyphenated(l.securityBioRowFace)), row ? findsOneWidget : findsNothing, reason: status.name);
      if (subtitle != null) expect(find.text(keepHyphenated(subtitle)), findsOneWidget, reason: status.name);
      expect(
        find.text(keepHyphenated(l.securityBioOpenSettings)),
        settings ? findsOneWidget : findsNothing,
        reason: status.name,
      );
      await tester.pumpWidget(const SizedBox());
    }

    await check(BioStatus.ready, row: true, subtitle: l.securityBioHint);
    await check(BioStatus.notEnrolled, row: true, subtitle: l.securityBioUnavailable, settings: true);
    await check(BioStatus.permissionDenied, row: true, subtitle: l.securityBioUnavailable, settings: true);
    await check(BioStatus.weakOnly, row: true, subtitle: l.securityBioWeak);
    await check(BioStatus.lockedOut, row: true, subtitle: l.securityBioUnavailable);
    await check(BioStatus.noHardware, row: false);
    await check(BioStatus.unknown, row: false);
  });

  testWidgets('"Open settings" is an app-initiated trip to the phone settings', (tester) async {
    final app = LockTestApp(config: fakeLockConfig(), bio: const BiometricSupport(BioKind.face, BioStatus.notEnrolled));
    await app.pump(tester);
    await tester.tap(find.text(keepHyphenated(l.securityBioOpenSettings)));
    await tester.pump();
    expect(app.shield.calls, contains('openSettings'));
  });

  testWidgets('biometrics on: without sudo the PIN is asked first, then the system prompt', (tester) async {
    final app = LockTestApp(config: fakeLockConfig());
    final c = await app.pump(tester);
    expect(c.read(appLockProvider).phase, AppLockPhase.locked);
    await c.read(appLockProvider.notifier).submitPin(_pin());
    await settle(tester);
    await tester.tap(find.text(keepHyphenated(l.securityBioRowFace)));
    await settle(tester);
    expect(app.modes, ['verify']);
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester);
    expect(app.fakeBio.prompts, 1);
    expect(app.store.config!.settings.biometric, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch).at(1)).value, isTrue);
    // O'chirish — darhol, PIN-kodsiz.
    await tester.tap(find.text(keepHyphenated(l.securityBioRowFace)));
    await settle(tester);
    expect(app.store.config!.settings.biometric, isFalse);
    expect(app.modes, ['verify']);
  });

  testWidgets('auto-lock: a select sheet (no dropdown); shorter saves, longer asks the PIN', (tester) async {
    final app = LockTestApp(config: fakeLockConfig(delaySec: 300));
    final c = await app.pump(tester);
    await c.read(appLockProvider.notifier).submitPin(_pin());
    await settle(tester);
    expect(find.text(keepHyphenated(l.securityAutoLockMinutes(5))), findsOneWidget);
    await tester.tap(find.text(keepHyphenated(l.securityAutoLock)));
    await settle(tester);
    expect(find.byType(DropdownButton<int>), findsNothing);
    expect(find.text(keepHyphenated(l.securityAutoLockSheet)), findsOneWidget);
    await tester.tap(find.text(keepHyphenated(l.securityAutoLockMinutes(1))));
    await settle(tester);
    expect(app.store.config!.settings.delaySec, 60);
    expect(app.modes, isEmpty);

    await tester.tap(find.text(keepHyphenated(l.securityAutoLock)));
    await settle(tester);
    await tester.tap(find.text(keepHyphenated(l.securityAutoLockMinutes(15))));
    await settle(tester);
    expect(app.modes, ['verify']);
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester);
    expect(app.store.config!.settings.delaySec, 900);
  });

  testWidgets('change row opens the change flow; switching the lock off asks the PIN', (tester) async {
    final app = LockTestApp(config: fakeLockConfig());
    final c = await app.pump(tester);
    await c.read(appLockProvider.notifier).submitPin(_pin());
    await settle(tester);
    await tester.tap(find.text(keepHyphenated(l.securityChangePin)));
    await settle(tester);
    expect(app.modes, ['change']);
    await tester.tap(find.bySemanticsLabel(l.commonClose));
    await settle(tester);
    await tester.tap(find.text(keepHyphenated(l.securityPinSwitch)));
    await settle(tester);
    expect(app.modes, ['change', 'off']);
    await typePin(tester, [1, 3, 5, 7]);
    await settle(tester);
    expect(c.read(appLockProvider).phase, AppLockPhase.off);
    expect(find.text(keepHyphenated(l.securityLockOffDone)), findsOneWidget);
    expect(find.text(keepHyphenated(l.securityAutoLock)), findsNothing);
  });

  testWidgets('read error: one row with retry', (tester) async {
    final app = LockTestApp(config: fakeLockConfig());
    app.store.throwOnRead = LockStoreErrorKind.io;
    final c = await app.pump(tester);
    expect(c.read(appLockProvider).phase, AppLockPhase.error);
    expect(find.text(keepHyphenated(l.securityLoadFailed)), findsOneWidget);
    app.store.throwOnRead = null;
    await tester.tap(find.text(keepHyphenated(l.commonRetry)));
    await settle(tester);
    expect(c.read(appLockProvider).phase, AppLockPhase.locked);
  });

  group('320 pt, large text, languages (real fonts)', () {
    for (final scale in const [1.3, 2.0]) {
      for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
        testWidgets('×$scale $lang', (tester) async {
          final app = LockTestApp(config: fakeLockConfig(biometric: true));
          final c = await app.pump(tester, size: const Size(320, 900), textScale: scale, lang: lang);
          await c.read(appLockProvider.notifier).submitPin(_pin());
          await settle(tester);
          expect(tester.takeException(), isNull);
          expect(find.byType(Switch), findsNWidgets(2));
        });
      }
    }
  });

  test('keepHyphenated keeps "PIN-kod" in one piece', () {
    expect(keepHyphenated('PIN-kod'), 'PIN-⁠kod');
    expect(keepHyphenated('a - b'), 'a - b');
  });
}

Uint8List _pin() => Uint8List.fromList(const [1, 3, 5, 7]);
