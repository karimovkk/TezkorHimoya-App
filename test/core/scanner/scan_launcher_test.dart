import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_tile.dart';

import '../../../test_preview/fakes/scanner_edit_fakes.dart';
import '../../../test_preview/fakes/scanner_fakes.dart';

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

late AppLocalizations l;

/// Bosh sahifa sarlavhasi va haqiqiy router (ko'rib chiqish yo'li bilan).
Future<GoRouter> _pump(WidgetTester tester, {List<Override> overrides = const [], String role = 'client'}) async {
  tester.view.physicalSize = const Size(393, 852) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: HomeTopBar()),
                // Skanerni bevosita ochuvchi (bosh sahifadagi kamera tugmasi kabi): sarlavhadagi kamera
                // 2026-11-24 dan avval skaner bosh sahifasini ochadi.
                Consumer(
                  builder: (context, ref, _) => (ref.watch(scannerAvailableProvider).value ?? false)
                      ? TextButton(
                          key: const ValueKey('start-scan'),
                          onPressed: () => ScanLauncher.start(context),
                          child: const Text('scan'),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: Routes.scans,
        builder: (_, _) => const Scaffold(body: Text('scans hub')),
      ),
      GoRoute(
        path: Routes.scanReview,
        builder: (_, s) => ScanReviewScreen(fromList: s.uri.queryParameters['from'] == 'list'),
      ),
      GoRoute(
        path: Routes.support,
        builder: (_, _) => const Scaffold(body: Text('support')),
      ),
    ],
  );
  addTearDown(router.dispose);
  // Bir testda bir necha marta: avvalgi daraxt (va undagi xabarlar) tozalanadi.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(() => ScanFakeSession(role)),
        badgesProvider.overrideWith(_Badges.new),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        scaffoldMessengerKey: rootMessengerKey,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// Skaner soxtasi + ko'rib chiqish uchun soxtalar; mavjudlik — skanerning o'zidan.
List<Override> _scanner(FakeDocScanner scanner) => [
  ...scannerOverrides(scanner: scanner, role: null, available: null, files: EditScanFiles()),
  ...scanEditOverrides(),
];

Finder get _camera => find.byKey(const ValueKey('start-scan'));

Finder get _headerCamera => find.byTooltip(l.scannerTooltip);

void main() {
  setUp(() => ScanReviewScreen.studio = false);
  tearDown(() => ScanReviewScreen.studio = true);
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('header camera opens the scanner home (CamScanner-like), not the camera', (tester) async {
    final scanner = FakeDocScanner();
    await _pump(tester, overrides: _scanner(scanner));
    await tester.tap(_headerCamera);
    await tester.pumpAndSettle();
    expect(find.text('scans hub'), findsOneWidget);
  });

  testWidgets('no scanner (widget tests, simulator, no Play services): the camera is not drawn', (tester) async {
    await _pump(tester);
    expect(_camera, findsNothing);
    expect(find.byTooltip(l.commonSupport), findsOneWidget);
  });

  testWidgets('both roles: the camera sits before support, same size and colour', (tester) async {
    for (final role in ['client', 'advokat', 'yurist']) {
      await _pump(tester, role: role, overrides: [scannerAvailableProvider.overrideWith((ref) async => true)]);
      expect(_headerCamera, findsOneWidget, reason: role);
      expect(tester.getCenter(_headerCamera).dx, lessThan(tester.getCenter(find.byTooltip(l.commonSupport)).dx));
      final camera = tester.widget<Icon>(find.descendant(of: _headerCamera, matching: find.byType(Icon)));
      final support = tester.widget<Icon>(
        find.descendant(of: find.byTooltip(l.commonSupport), matching: find.byType(Icon)),
      );
      expect(camera.icon, AppIcons.cameraFill);
      expect((camera.size, camera.color), (support.size, support.color), reason: role);
      // Sarlavhadagi boshqa tugmalar bilan bir xil o'lcham (tema IconButton'i).
      Size button(Finder f) => tester.getSize(find.ancestor(of: f, matching: find.byType(IconButton)).first);
      expect(button(_headerCamera), button(find.byTooltip(l.commonSupport)));
    }
  });

  testWidgets('tap: the scanner opens; when the camera closes the review opens with the pages', (tester) async {
    final scanner = FakeDocScanner(replies: [scanPages(3)]);
    final router = await _pump(tester, overrides: _scanner(scanner));
    expect(_camera, findsOneWidget);
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(scanner.calls.single, (method: 'scanPages', maxPages: ScanLimits.maxPages));
    expect(router.state.uri.toString(), Routes.scanReview, reason: 'not "from the list"');
    expect(find.byType(ScanPageTile), findsNWidgets(3));
    expect(ScanLauncher.debugRunning, isFalse);
  });

  testWidgets('cancelled scan: nothing opens', (tester) async {
    final scanner = FakeDocScanner(replies: [null]);
    final router = await _pump(tester, overrides: _scanner(scanner));
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('double tap opens one scanner', (tester) async {
    final scanner = FakeDocScanner(replies: [null])..hold = Completer<void>();
    await _pump(tester, overrides: _scanner(scanner));
    await tester.tap(_camera);
    await tester.tap(_camera);
    await tester.pump();
    expect(scanner.calls, hasLength(1));
    expect(ScanLauncher.debugRunning, isTrue);
    scanner.hold!.complete();
    await tester.pumpAndSettle();
    expect(ScanLauncher.debugRunning, isFalse);
  });

  testWidgets('app lock covering the screen: the scanner is not opened', (tester) async {
    final scanner = FakeDocScanner(replies: [scanPages(1)]);
    await _pump(tester, overrides: _scanner(scanner));
    final off = AppLockTrip.registerBlocking(() => true);
    addTearDown(off);
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(scanner.calls, isEmpty);
  });

  testWidgets('camera access denied: a sheet with "Open settings"', (tester) async {
    final scanner = FakeDocScanner(replies: [const DocScanException('camera_denied')]);
    await _pump(tester, overrides: _scanner(scanner));
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(find.text(l.scannerCameraTitle), findsOneWidget);
    await tester.tap(find.text(l.scannerOpenSettings));
    await tester.pumpAndSettle();
    expect(scanner.settingsOpened, 1);
    expect(find.text(l.scannerCameraTitle), findsNothing);
  });

  testWidgets('"unavailable" from the native side: a short note and the camera hides', (tester) async {
    final scanner = FakeDocScanner(replies: [const DocScanException('unavailable')]);
    await _pump(tester, overrides: _scanner(scanner));
    scanner.available = false;
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(find.text(l.scannerUnavailable), findsOneWidget);
    expect(_camera, findsNothing);
  });

  testWidgets('other errors before the camera closes: a short note; "busy" is silent', (tester) async {
    for (final (code, text) in [
      ('network', l.scannerNetwork),
      ('camera_restricted', l.scannerCameraRestricted),
      ('scan', l.scannerFailed),
    ]) {
      final scanner = FakeDocScanner(replies: [DocScanException(code)]);
      await _pump(tester, overrides: _scanner(scanner));
      await tester.tap(_camera);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget, reason: code);
    }
    final scanner = FakeDocScanner(replies: [const DocScanException('busy')]);
    await _pump(tester, overrides: _scanner(scanner));
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('pages failed to write after the camera closed: the review explains and offers to scan again', (
    tester,
  ) async {
    final scanner = FakeDocScanner(replies: [scanPages(2), const DocScanException('write')])..captureFirst = true;
    // Avval "captured" (sahifa ochiladi), keyin yozish xatosi.
    scanner.replies.removeAt(0);
    final real = _CapturedThenFails(scanner);
    final router = await _pump(tester, overrides: _scanner(real));
    await tester.tap(_camera);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.scanReview);
    expect(find.text(l.scannerWriteFailed), findsOneWidget);
    expect(find.text(l.scannerNew), findsOneWidget);
  });

  test('routes: "Skanerlarim" and the review are open to every signed-in role (limited sellers too)', () {
    expect(Routes.scans, '/scans');
    expect(Routes.scanReviewFor(), '/scans/review');
    expect(Routes.scanReviewFor(fromList: true), '/scans/review?from=list');
    expect(Routes.isTabRoot(Routes.scans), isFalse);
    AppUser user(String role, {String status = 'active'}) =>
        AppUser.fromJson({'id': 'u1', 'role': role, 'account_status': status, 'phone': '+998901234567'});
    SessionState signedIn(AppUser u) =>
        SessionState(status: AuthStatus.signedIn, user: u, policy: const RolePolicyState.off());
    String? go(SessionState s, String path, {bool consent = false}) =>
        appRedirect(session: s, consentRequired: consent, path: path);
    for (final path in [Routes.scans, Routes.scanReview]) {
      expect(go(signedIn(user('client')), path), isNull);
      for (final role in ['advokat', 'yurist', 'advokat_tashkiloti']) {
        expect(go(signedIn(user(role)), path), isNull, reason: role);
        expect(go(signedIn(user(role, status: 'pending')), path), isNull, reason: '$role pending');
        expect(sellerLimitedAllows(path, user(role).appRole), isTrue, reason: role);
      }
      expect(go(signedIn(user('call_center')), path), Routes.useWeb);
      expect(go(const SessionState(status: AuthStatus.signedOut), path), Routes.welcome);
      expect(go(signedIn(user('client')), path, consent: true), Routes.consents);
    }
  });
}

/// `captured` chaqiriladi (ko'rib chiqish ochiladi), keyin varaqlarni yozib bo'lmaydi.
class _CapturedThenFails extends FakeDocScanner {
  _CapturedThenFails(FakeDocScanner base) : super(replies: base.replies);

  @override
  Future<DocScanPages?> scanPages({
    int maxPages = 30,
    double quality = 0.8,
    int maxSide = 2500,
    void Function(int pages, int total)? onCaptured,
  }) async {
    calls.add((method: 'scanPages', maxPages: maxPages));
    onCaptured?.call(2, 2);
    await Future<void>.delayed(Duration.zero);
    throw const DocScanException('write');
  }
}
