import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/bio_labels.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_dots.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/app_harness.dart';

late AppLocalizations l;

Finder _text(String s) => find.text(keepHyphenated(s));

class _Env {
  _Env({
    LockAttempts? attempts,
    bool biometric = false,
    BiometricSupport bio = const BiometricSupport(BioKind.none, BioStatus.noHardware),
    List<BioOutcome>? outcomes,
  }) : store = MemoryLockStore(
         config: fakeLockConfig(biometric: biometric),
         attempts: attempts,
       ),
       fakeBio = FakeBio(support: bio, outcomes: outcomes ?? [BioOutcome.systemCanceled, BioOutcome.systemCanceled]);

  final MemoryLockStore store;
  final FakeBio fakeBio;
  final clock = FakeClock();
  late RecordingSession session;

  List<Override> get overrides => [
    sessionProvider.overrideWith(() => session = RecordingSession()),
    ...appLockTestOverrides(store: store, fakeBio: fakeBio, clock: clock),
  ];
}

Future<_Env> _pump(
  WidgetTester tester, {
  _Env? env,
  Size size = const Size(393, 852),
  double textScale = 1,
  String lang = 'uz',
}) async {
  final e = env ?? _Env();
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    appHarness(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: const Material(type: MaterialType.transparency, child: LockScreen()),
        ),
      ),
      overrides: e.overrides,
      locale: previewLocale(lang),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  return e;
}

ProviderContainer _c(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(LockScreen)));

Future<void> _type(WidgetTester tester, List<int> digits) async {
  for (final d in digits) {
    await tester.tap(find.bySemanticsLabel('$d'));
    await tester.pump(const Duration(milliseconds: 40));
  }
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    l = await AppLocalizations.delegate.load(const Locale('uz'));
  });

  testWidgets('default view: title, empty dots, forgot link; no personal data', (tester) async {
    await _pump(tester);
    expect(_text(l.securityLockTitle), findsOneWidget);
    expect(find.bySemanticsLabel('PIN-kod: 0 / 4'), findsOneWidget);
    expect(_text(l.securityLockForgot), findsOneWidget);
    expect(find.textContaining('Ali'), findsNothing);
    expect(find.textContaining('Valiyev'), findsNothing);
    expect(find.textContaining('998'), findsNothing);
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(region.value, SystemUiOverlayStyle.light);
  });

  testWidgets('right PIN opens; wrong PIN shows the message and shakes', (tester) async {
    await _pump(tester);
    await _type(tester, [2, 4, 6, 9]);
    expect(_text(l.securityLockWrong), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('PIN-kod: 0 / 4'), findsOneWidget, reason: 'reset after the shake');
    await _type(tester, [1, 3, 5, 7]);
    expect(_c(tester).read(appLockProvider).phase, AppLockPhase.open);
  });

  testWidgets('cooldown: 00:30 then 00:29, keypad off, forgot still works', (tester) async {
    final env = _Env();
    env.store.attempts = LockAttempts(
      uid: 'u1',
      failed: 5,
      until: env.clock.wall.add(const Duration(seconds: 30)).millisecondsSinceEpoch,
      at: env.clock.wall.millisecondsSinceEpoch,
    );
    await _pump(tester, env: env);
    expect(find.text('00:30'), findsOneWidget);
    expect(_text(l.securityLockCooldown), findsOneWidget);
    env.clock.advance(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:29'), findsOneWidget);
    await _type(tester, [1]);
    expect(find.text('00:29'), findsOneWidget, reason: 'digits are ignored');
    await tester.tap(_text(l.securityLockForgot));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(_text(l.securityForgotTitle), findsOneWidget);
  });

  testWidgets('warnings: 5 → 4 tries… last try at 9 (the last two are emphasised)', (tester) async {
    for (final failed in [5, 6, 7, 8]) {
      final env = _Env(
        attempts: LockAttempts(uid: 'u1', failed: failed, at: 0),
      );
      await _pump(tester, env: env);
      final warn = find.textContaining(keepHyphenated(l.securityLockWarnSignOut(10 - failed)));
      expect(warn, findsOneWidget, reason: '$failed');
      // 8-xatodan (2 urinish qolganda) — qalin, oq va ogohlantirish belgisi bilan.
      expect(find.byIcon(AppIcons.warning), failed >= 8 ? findsOneWidget : findsNothing, reason: '$failed');
      await tester.pumpWidget(const SizedBox());
    }
    await _pump(
      tester,
      env: _Env(attempts: const LockAttempts(uid: 'u1', failed: 9, at: 0)),
    );
    expect(find.textContaining(keepHyphenated(l.securityLockWarnSignOut(1))), findsOneWidget);
    expect(find.byIcon(AppIcons.warning), findsOneWidget);
    expect(l.securityLockWarnSignOut(1), contains('Oxirgi urinish'));
  });

  testWidgets('after a wait ends, the old "wrong PIN" does not come back by itself', (tester) async {
    final env = _Env(attempts: const LockAttempts(uid: 'u1', failed: 8, at: 0));
    await _pump(tester, env: env);
    await _type(tester, [2, 4, 6, 9]);
    await tester.pump(const Duration(seconds: 1));
    expect(_c(tester).read(appLockProvider).failed, 9);
    expect(_text(l.securityLockCooldown), findsOneWidget);
    env.clock.advance(const Duration(minutes: 60));
    await tester.pump(const Duration(minutes: 60));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_c(tester).read(appLockProvider).inCooldown, isFalse);
    expect(_text(l.securityLockWrong), findsNothing, reason: 'nothing was typed');
    expect(_text(l.securityLockCooldown), findsNothing);
    expect(find.textContaining(keepHyphenated(l.securityLockWarnSignOut(1))), findsOneWidget);
  });

  testWidgets('biometric key: a label for every kind; hidden when not ready', (tester) async {
    for (final kind in [
      BioKind.face,
      BioKind.touch,
      BioKind.fingerprint,
      BioKind.faceUnlock,
      BioKind.fingerprintOrFace,
      BioKind.other,
    ]) {
      await _pump(tester, env: _Env(biometric: true, bio: BiometricSupport(kind, BioStatus.ready)));
      expect(find.bySemanticsLabel(bioTitle(l, kind)), findsOneWidget, reason: kind.name);
      expect(find.byIcon(bioIcon(kind)), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
    await _pump(tester, env: _Env(biometric: true, bio: const BiometricSupport(BioKind.face, BioStatus.notEnrolled)));
    expect(find.byIcon(AppIcons.faceId), findsNothing);
  });

  testWidgets('biometric lockout: the key stays, dimmed and disabled', (tester) async {
    await _pump(
      tester,
      env: _Env(
        biometric: true,
        bio: const BiometricSupport(BioKind.face, BioStatus.ready),
        outcomes: [BioOutcome.lockedOut],
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(_text(l.securityBioLocked(l.securityBioNameFace)), findsOneWidget);
    final key = find.ancestor(of: find.byIcon(AppIcons.faceId), matching: find.byType(AnimatedOpacity)).first;
    expect(tester.widget<AnimatedOpacity>(key).opacity, 0.35);
  });

  testWidgets('forgot → confirm signs out once; cancel returns to the keypad', (tester) async {
    final env = await _pump(tester);
    await tester.tap(_text(l.securityLockForgot));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(_text(l.commonCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PinDots), findsOneWidget);
    await tester.tap(_text(l.securityLockForgot));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(_text(l.securityForgotConfirm));
    await tester.pump();
    expect(env.session.signOuts, 1);
  });

  testWidgets('terminal panel after 10 failures; "Tushunarli" dismisses it', (tester) async {
    await _pump(
      tester,
      env: _Env(attempts: const LockAttempts(uid: 'u1', failed: 10, at: 0)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(_text(l.securitySignedOutTitle), findsOneWidget);
    expect(find.textContaining('10 marta'), findsOneWidget);
    await tester.tap(_text(l.securityGotIt));
    await tester.pump();
    expect(_c(tester).read(appLockProvider).terminal, isFalse);
  });

  testWidgets('read error: retry reloads; the CTA signs out', (tester) async {
    final env = _Env();
    env.store.throwOnRead = LockStoreErrorKind.io;
    await _pump(tester, env: env);
    expect(_text(l.securityReadErrorTitle), findsOneWidget);
    env.store.throwOnRead = null;
    await tester.tap(_text(l.commonRetry));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_c(tester).read(appLockProvider).phase, AppLockPhase.locked);
    expect(_text(l.securityLockTitle), findsOneWidget);
  });

  group('sizes, text scale and languages (real fonts)', () {
    for (final size in const [Size(320, 568), Size(375, 667), Size(393, 852), Size(852, 393)]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
          testWidgets('${size.width.toInt()}×${size.height.toInt()} ×$scale $lang', (tester) async {
            await _pump(
              tester,
              env: _Env(attempts: const LockAttempts(uid: 'u1', failed: 6, at: 0)),
              size: size,
              textScale: scale,
              lang: lang,
            );
            expect(tester.takeException(), isNull);
            for (final t in tester.widgetList<Text>(find.byType(Text))) {
              expect(t.data ?? '', isNot(contains('…')));
            }
          });
        }
      }
    }
  });
}
