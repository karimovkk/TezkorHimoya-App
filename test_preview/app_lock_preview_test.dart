// Ilova qulfi ko'rinishlari: qulf ekrani (holatlar, o'lchamlar, tillar),
// parda, sovuq ochilish kadrlari, sozlama va PIN-kod sahifalari.
//
//   flutter test test_preview/app_lock_preview_test.dart → build/previews/app_lock_*.png,
//   security_lock_*.png, pin_*.png
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_reveal_view.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart' show keepHyphenated;
import 'package:tezkor_himoya_app/core/widgets/app_lock/privacy_cover.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/intro_replica.dart';
import 'package:tezkor_himoya_app/features/profile/ui/app_lock_pin_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/profile_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_screen.dart';

import 'fakes/app_lock_fakes.dart';
import 'fakes/base_fakes.dart';
import 'fakes/profile_fakes.dart';
import 'preview_harness.dart';

const _face = BiometricSupport(BioKind.face, BioStatus.ready);

List<Override> _lock({
  bool biometric = false,
  BiometricSupport bio = const BiometricSupport(BioKind.none, BioStatus.noHardware),
  LockAttempts? attempts,
  bool enabled = true,
  FakeBio? fakeBio,
  FakeClock? clock,
  MemoryLockStore? store,
}) => [
  sessionProvider.overrideWith(() => RecordingSession()),
  ...appLockTestOverrides(
    config: enabled ? fakeLockConfig(biometric: biometric) : null,
    attempts: attempts,
    bio: bio,
    // Avtomatik biometrik so'rov ko'rinishni ochib yubormasin.
    fakeBio: fakeBio ?? FakeBio(support: bio, outcomes: [BioOutcome.systemCanceled, BioOutcome.systemCanceled]),
    clock: clock,
    store: store,
  ),
];

/// Har ko'rinish yangi `ProviderScope` bilan (oldingi holat qolmasin) va
/// telefondagidek xavfsiz chetlar bilan (iPhone: 59/34 pt, 320 pt — 20 pt,
/// yotqizilgan — yon chetlar).
Future<void> _preview(
  WidgetTester tester,
  String name,
  Widget child, {
  List<Override> overrides = const [],
  Size size = const Size(393, 852),
  String lang = 'uz',
  bool dark = false,
  double textScale = 1,
}) async {
  await tester.pumpWidget(const SizedBox());
  final landscape = size.width > size.height;
  // Uy tugmali telefonlar (SE, 8; 320 × 568, 375 × 667) — status bar 20 pt, pastda chet yo'q.
  final small = (size.width <= 320 || size.height <= 700) && !landscape;
  final pad = landscape
      ? FakeViewPadding(left: 59 * 3, right: 59 * 3, bottom: 21 * 3)
      : small
      ? const FakeViewPadding(top: 20 * 3)
      : const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.padding = pad;
  tester.view.viewPadding = pad;
  await savePreview(
    tester,
    name,
    child,
    overrides: overrides,
    size: size,
    lang: lang,
    dark: dark,
    textScale: textScale,
  );
}

Widget _screen() => const Material(type: MaterialType.transparency, child: LockScreen());

/// Joriy kadrni saqlaydi ([wait] dan keyin).
Future<void> _shot(WidgetTester tester, String name, {Duration wait = const Duration(milliseconds: 600)}) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  // Animatsiyalar birinchi kadrda boshlanadi — keyin kutiladi.
  await tester.pump();
  await tester.pump(wait);
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _type(WidgetTester tester, List<int> digits) async {
  for (final d in digits) {
    await tester.tap(find.text('$d').last);
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<List<Override>> _settings({
  LockAttempts? attempts,
  bool enabled = false,
  BiometricSupport bio = _face,
  bool biometric = false,
  FakeClock? clock,
}) async {
  // test_preview/ — test papkasi emas, lekin bu ham test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [
    sessionProvider.overrideWith(() => RecordingSession()),
    badgesProvider.overrideWith(PreviewBadges.new),
    userSocketProvider.overrideWithValue(PreviewUserSocket()),
    prefsProvider.overrideWithValue(prefs),
    ...profilePreviewOverrides(),
    ...appLockTestOverrides(
      config: enabled ? fakeLockConfig(biometric: biometric) : null,
      attempts: attempts,
      bio: bio,
      clock: clock,
    ),
  ];
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  group('lock screen 393×852', () {
    testWidgets('idle, typing, wrong, warning', (tester) async {
      await _preview(tester, 'app_lock_393_idle', _screen(), overrides: _lock());
      await _type(tester, [1, 3]);
      await _shot(tester, 'app_lock_393_typing', wait: const Duration(milliseconds: 300));
      await _type(tester, [9, 9]);
      await _shot(tester, 'app_lock_393_wrong', wait: const Duration(milliseconds: 220));
    });

    testWidgets('warning after 6 failures, cooldown, last try', (tester) async {
      await _preview(
        tester,
        'app_lock_393_warn',
        _screen(),
        overrides: _lock(attempts: const LockAttempts(uid: 'u1', failed: 6, at: 0)),
      );
      final clock = FakeClock();
      await _preview(
        tester,
        'app_lock_393_cooldown',
        _screen(),
        overrides: _lock(
          clock: clock,
          attempts: LockAttempts(
            uid: 'u1',
            failed: 5,
            until: clock.wall.add(const Duration(seconds: 30)).millisecondsSinceEpoch,
            at: clock.wall.millisecondsSinceEpoch,
          ),
        ),
      );
      await _preview(
        tester,
        'app_lock_393_last',
        _screen(),
        overrides: _lock(attempts: const LockAttempts(uid: 'u1', failed: 9, at: 0)),
      );
    });

    testWidgets('Face ID key, biometric lockout, forgot', (tester) async {
      await _preview(tester, 'app_lock_393_face_id', _screen(), overrides: _lock(biometric: true, bio: _face));
      await _preview(
        tester,
        'app_lock_393_bio_locked',
        _screen(),
        overrides: _lock(
          biometric: true,
          bio: _face,
          fakeBio: FakeBio(support: _face, outcomes: [BioOutcome.lockedOut]),
        ),
      );
      await _preview(tester, 'app_lock_393_forgot', _screen(), overrides: _lock());
      await tester.tap(find.text(keepHyphenated("PIN-kodni unutdingizmi?")));
      await _shot(tester, 'app_lock_393_forgot', wait: const Duration(milliseconds: 800));
    });

    testWidgets('signed out, read error, incoming call, dark', (tester) async {
      await _preview(
        tester,
        'app_lock_393_signed_out',
        _screen(),
        overrides: _lock(attempts: const LockAttempts(uid: 'u1', failed: 10, at: 0)),
      );
      final store = MemoryLockStore(config: fakeLockConfig())..throwOnRead = LockStoreErrorKind.io;
      await _preview(tester, 'app_lock_393_error', _screen(), overrides: _lock(store: store));
      await _preview(
        tester,
        'app_lock_393_incoming_call',
        const Material(type: MaterialType.transparency, child: LockScreen(incomingCall: true)),
        overrides: _lock(),
      );
      await _preview(tester, 'app_lock_393_dark', _screen(), overrides: _lock(biometric: true, bio: _face), dark: true);
    });
  });

  group('lock screen 375×667 (iPhone SE / 8)', () {
    testWidgets('idle, incoming call, last try', (tester) async {
      const s = Size(375, 667);
      await _preview(tester, 'app_lock_375_idle', _screen(), overrides: _lock(), size: s);
      await _preview(
        tester,
        'app_lock_375_incoming_call',
        const Material(type: MaterialType.transparency, child: LockScreen(incomingCall: true)),
        overrides: _lock(),
        size: s,
      );
      await _preview(
        tester,
        'app_lock_375_last',
        _screen(),
        overrides: _lock(attempts: const LockAttempts(uid: 'u1', failed: 9, at: 0)),
        size: s,
      );
      await _preview(tester, 'app_lock_375_cover', const PrivacyCover(), size: s);
    });
  });

  group('lock screen small, large text, languages, landscape', () {
    testWidgets('320×568', (tester) async {
      const s = Size(320, 568);
      await _preview(tester, 'app_lock_320_x1', _screen(), overrides: _lock(), size: s);
      await _preview(tester, 'app_lock_320_x13', _screen(), overrides: _lock(), size: s, textScale: 1.3);
      await _preview(
        tester,
        'app_lock_320_x2',
        _screen(),
        overrides: _lock(attempts: const LockAttempts(uid: 'u1', failed: 7, at: 0)),
        size: s,
        textScale: 2,
      );
      await _preview(
        tester,
        'app_lock_320_ru_x2',
        _screen(),
        overrides: _lock(attempts: const LockAttempts(uid: 'u1', failed: 6, at: 0)),
        size: s,
        textScale: 2,
        lang: 'ru',
      );
      await _preview(
        tester,
        'app_lock_320_cyrl_x13',
        _screen(),
        overrides: _lock(),
        size: s,
        textScale: 1.3,
        lang: 'uz_Cyrl',
      );
    });

    testWidgets('landscape', (tester) async {
      await _preview(
        tester,
        'app_lock_land_852x393',
        _screen(),
        overrides: _lock(biometric: true, bio: _face),
        size: const Size(852, 393),
      );
      await _preview(tester, 'app_lock_land_568x320', _screen(), overrides: _lock(), size: const Size(568, 320));
    });
  });

  group('cover and cold reveal', () {
    testWidgets('privacy cover', (tester) async {
      await _preview(tester, 'app_lock_cover', const PrivacyCover());
      await _preview(tester, 'app_lock_cover_dark', const PrivacyCover(), dark: true);
    });

    testWidgets('intro reveal frames and the splash reference', (tester) async {
      await _preview(tester, 'app_lock_intro_splash_ref', const IntroReplica());
      for (final t in [0, 35, 70, 100]) {
        final progress = AlwaysStoppedAnimation<double>(t / 100);
        await _preview(
          tester,
          'app_lock_intro_$t',
          Builder(
            builder: (context) => Material(
              type: MaterialType.transparency,
              child: LockRevealView(
                progress: progress,
                child: LockScreen(entrance: LockEntrance.cold(progress, MediaQuery.of(context))),
              ),
            ),
          ),
          overrides: _lock(),
        );
      }
    });
  });

  group('settings', () {
    testWidgets('security screen: off, on, unavailable biometrics, dark, ru, 320 ×2', (tester) async {
      await _preview(tester, 'security_lock_off', const SecurityScreen(), overrides: await _settings());
      await _preview(
        tester,
        'security_lock_on',
        const SecurityScreen(),
        overrides: await _settings(enabled: true, biometric: true),
        size: const Size(393, 1100),
      );
      await _preview(
        tester,
        'security_lock_bio_unavailable',
        const SecurityScreen(),
        overrides: await _settings(enabled: true, bio: const BiometricSupport(BioKind.face, BioStatus.notEnrolled)),
      );
      await _preview(
        tester,
        'security_lock_dark',
        const SecurityScreen(),
        overrides: await _settings(enabled: true),
        dark: true,
      );
      await _preview(
        tester,
        'security_lock_ru',
        const SecurityScreen(),
        overrides: await _settings(enabled: true),
        lang: 'ru',
      );
      await _preview(
        tester,
        'security_lock_320_x2',
        const SecurityScreen(),
        overrides: await _settings(enabled: true, biometric: true),
        size: const Size(320, 1400),
        textScale: 2,
      );
    });

    testWidgets('profile tile', (tester) async {
      await _preview(
        tester,
        'profile_security_tile',
        const ProfileScreen(),
        overrides: await _settings(enabled: true),
        size: const Size(393, 1500),
      );
    });
  });

  group('PIN flows', () {
    testWidgets('create: first step, weak, mismatch, done with Face ID offer', (tester) async {
      final o = await _settings(bio: _face);
      await _preview(tester, 'pin_create', const AppLockPinScreen(mode: 'create'), overrides: o);
      await _type(tester, [1, 1, 1, 1]);
      await _shot(tester, 'pin_create_weak', wait: const Duration(milliseconds: 260));
      await tester.pump(const Duration(seconds: 1));
      await _type(tester, [1, 3, 5, 7]);
      await tester.pump(const Duration(milliseconds: 700));
      await _type(tester, [1, 3, 5, 8]);
      await _shot(tester, 'pin_repeat_mismatch', wait: const Duration(milliseconds: 260));
      await tester.pump(const Duration(seconds: 2));
      await _type(tester, [1, 3, 5, 7]);
      await tester.pump(const Duration(milliseconds: 700));
      await _type(tester, [1, 3, 5, 7]);
      await _shot(tester, 'pin_done_bio', wait: const Duration(milliseconds: 1500));
    });

    testWidgets('create without biometrics → done', (tester) async {
      final o = await _settings(bio: const BiometricSupport(BioKind.none, BioStatus.noHardware));
      await _preview(tester, 'pin_done', const AppLockPinScreen(mode: 'create'), overrides: o);
      await _type(tester, [2, 4, 6, 9]);
      await tester.pump(const Duration(milliseconds: 700));
      await _type(tester, [2, 4, 6, 9]);
      await _shot(tester, 'pin_done', wait: const Duration(milliseconds: 1500));
    });

    testWidgets('change, off, verify with a cooldown, 320 ×2', (tester) async {
      await _preview(
        tester,
        'pin_change_current',
        const AppLockPinScreen(mode: 'change'),
        overrides: await _settings(enabled: true),
      );
      // Joriy kod to'g'ri — "Yangi PIN-kod" qadami (belgi, nuqtalar, tugmalar joyida).
      // Sozlama qulf ochiq turganda ishlaydi — avval qulf ochiladi.
      final c = ProviderScope.containerOf(tester.element(find.byType(AppLockPinScreen)));
      await c.read(appLockProvider.notifier).submitPin(Uint8List.fromList(const [1, 3, 5, 7]));
      await tester.pump(const Duration(milliseconds: 300));
      await _type(tester, [1, 3, 5, 7]);
      await _shot(tester, 'pin_change_new', wait: const Duration(milliseconds: 900));
      await _preview(tester, 'pin_off', const AppLockPinScreen(mode: 'off'), overrides: await _settings(enabled: true));
      final clock = FakeClock();
      await _preview(
        tester,
        'pin_verify_cooldown',
        const AppLockPinScreen(mode: 'verify'),
        overrides: await _settings(
          enabled: true,
          clock: clock,
          attempts: LockAttempts(
            uid: 'u1',
            failed: 6,
            until: clock.wall.add(const Duration(minutes: 1)).millisecondsSinceEpoch,
            at: clock.wall.millisecondsSinceEpoch,
          ),
        ),
      );
      await _preview(
        tester,
        'pin_create_320_x2',
        const AppLockPinScreen(mode: 'create'),
        overrides: await _settings(),
        size: const Size(320, 568),
        textScale: 2,
      );
    });
  });
}
