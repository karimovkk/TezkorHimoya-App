import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/profile/ui/app_lock_pin_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/app_lock_section.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';
import '../../../test_preview/preview_harness.dart' show previewLocale;

/// Ilova qulfi sozlamalari uchun sinov ilovasi: "Xavfsizlik" sahifasidagi
/// guruh va haqiqiy PIN-kod sahifasi (`Routes.appLockPin`) GoRouter bilan;
/// bog'liqliklar soxta (Keychain, local_auth, native kanal yo'q).
class LockTestApp {
  LockTestApp({
    LockConfig? config,
    LockAttempts? attempts,
    BiometricSupport bio = const BiometricSupport(BioKind.face, BioStatus.ready),
    List<BioOutcome>? outcomes,
  }) : store = MemoryLockStore(config: config, attempts: attempts),
       fakeBio = FakeBio(support: bio, outcomes: outcomes);

  final MemoryLockStore store;
  final FakeBio fakeBio;
  final clock = FakeClock();
  final shield = FakeShield();
  late RecordingSession session;

  /// PIN-kod sahifasi ochilgan rejimlar va natijalar.
  final modes = <String>[];
  final results = <Object?>[];

  late final GoRouter router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: const [AppLockSection()]),
        ),
      ),
      GoRoute(
        path: Routes.settingsAppLockPin,
        pageBuilder: (_, s) {
          final mode = s.uri.queryParameters['mode'] ?? 'verify';
          modes.add(mode);
          return MaterialPage<bool>(
            key: s.pageKey,
            fullscreenDialog: true,
            child: AppLockPinScreen(mode: mode),
          );
        },
      ),
      GoRoute(
        path: '/pin/:mode',
        builder: (_, s) => _Opener(mode: s.pathParameters['mode']!, results: results),
      ),
    ],
  );

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    String location = '/home',
    Size size = const Size(393, 852),
    double textScale = 1,
    String lang = 'uz',
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(router.dispose);
    router.go(location);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(() => session = RecordingSession()),
          ...appLockTestOverrides(store: store, fakeBio: fakeBio, clock: clock, shield: shield),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await settle(tester);
    return ProviderScope.containerOf(tester.element(find.byType(Router<Object>)));
  }
}

/// PIN-kod sahifasini ochadi va natijasini yozib qo'yadi.
class _Opener extends StatelessWidget {
  const _Opener({required this.mode, required this.results});

  final String mode;
  final List<Object?> results;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async => results.add(await context.push<bool>(Routes.appLockPin(mode))),
        child: Text('open $mode'),
      ),
    ),
  );
}

/// Animatsiyalar tugaguncha (cheksiz `IconBadge` urishi bor — pumpAndSettle emas).
Future<void> settle(WidgetTester tester, [Duration d = const Duration(milliseconds: 1500)]) async {
  for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// PIN-kod klaviaturasida raqamlar.
Future<void> typePin(WidgetTester tester, List<int> digits) async {
  for (final d in digits) {
    await tester.tap(find.bySemanticsLabel('$d'));
    await tester.pump(const Duration(milliseconds: 30));
  }
  await tester.pump();
}
