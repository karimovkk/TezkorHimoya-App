import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scans_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_tile.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_tile.dart';

import '../../../test_preview/fakes/scanner_edit_fakes.dart';
import '../../../test_preview/fakes/scanner_fakes.dart';

late AppLocalizations l;

Future<GoRouter> _pump(
  WidgetTester tester, {
  MemScansStore? store,
  FakeScanFiles? files,
  FakeDocScanner? scanner,
  bool available = true,
}) async {
  tester.view.physicalSize = const Size(393, 900) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.scans,
    routes: [
      GoRoute(path: Routes.scans, builder: (_, _) => const ScansScreen()),
      GoRoute(
        path: Routes.scanReview,
        builder: (_, s) => ScanReviewScreen(fromList: s.uri.queryParameters['from'] == 'list'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...scannerOverrides(
          store: store,
          files: files ?? EditScanFiles(),
          scanner: scanner ?? FakeDocScanner(available: available),
          available: available,
        ),
        ...scanEditOverrides(),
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

Future<void> _menu(WidgetTester tester, int index, String action) async {
  await tester.tap(find.byTooltip(l.scannerPageActions).at(index));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => ScanReviewScreen.studio = false);
  tearDown(() => ScanReviewScreen.studio = true);
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => ScansScreen.debugClock = () => scanPreviewNow);
  tearDown(() => ScansScreen.debugClock = null);

  testWidgets('grouped by day, newest first; a nameless (recovered) scan gets the default name', (tester) async {
    final samples = scanSamples();
    await _pump(tester, store: MemScansStore(samples));
    final ids = [for (final t in tester.widgetList<ScanTile>(find.byType(ScanTile))) t.scan.id];
    expect(ids, [for (final s in samples) s.id].take(ids.length).toList(), reason: 'newest first');
    expect(find.text(l.scannerToday), findsOneWidget);
    expect(find.text(l.scannerYesterday), findsOneWidget);
    expect(find.text('Pasport nusxasi'), findsOneWidget);
    // Nomsiz (tiklangan) skan — standart nom, mahalliy vaqt bilan.
    expect(find.text(ScanNames.defaultName(l, samples[2].createdAt)), findsOneWidget);
    expect(find.textContaining(l.scannerPages(6)), findsOneWidget);
    final total = find.text(l.scannerTotal(4, RecordingText.size(samples.fold(0, (a, s) => a + s.bytes))));
    await tester.scrollUntilVisible(total, 300, scrollable: find.byType(Scrollable).first);
    expect(total, findsOneWidget);
  });

  testWidgets('tapping a scan opens it in the in-app viewer with its name', (tester) async {
    final files = FakeScanFiles();
    await _pump(tester, store: MemScansStore(scanSamples()), files: files);
    await tester.tap(find.text('Pasport nusxasi'));
    await tester.pumpAndSettle();
    expect(files.viewed.single.path, '/fake/scans/20261121-121500-a1b2.pdf');
    expect(files.viewed.single.title, 'Pasport nusxasi');
    expect(files.viewed.single.fileName, 'Pasport nusxasi.pdf');
  });

  testWidgets('a missing file says so', (tester) async {
    final store = MemScansStore(scanSamples())..missingPdf = true;
    await _pump(tester, store: store);
    await tester.tap(find.text('Pasport nusxasi'));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerMissing), findsOneWidget);
  });

  testWidgets('⋮ → rename: empty is refused, a new name is saved and shown', (tester) async {
    final store = MemScansStore(scanSamples());
    await _pump(tester, store: store);
    await _menu(tester, 0, l.scannerRename);
    expect(find.text(l.scannerRenameTitle), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, '   ');
    await tester.tap(find.text(l.commonSave));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerRenameEmpty), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, '  ID karta   nusxasi ');
    await tester.tap(find.text(l.commonSave));
    await tester.pumpAndSettle();
    expect(store.renamed.single, (id: '20261121-121500-a1b2', name: 'ID karta nusxasi'));
    expect(find.text('ID karta nusxasi'), findsOneWidget);
    expect(find.text('Pasport nusxasi'), findsNothing);
  });

  testWidgets('⋮ → share: the PDF with a readable file name; a failure says so', (tester) async {
    final files = FakeScanFiles();
    await _pump(tester, store: MemScansStore(scanSamples()), files: files);
    await _menu(tester, 1, l.scannerShare);
    expect(files.shared.single, (
      path: '/fake/scans/20261121-084000-c3d4.pdf',
      fileName: 'Ijara shartnomasi — 2026-yil noyabr.pdf',
    ));
    files.ok = false;
    await _menu(tester, 1, l.scannerShare);
    expect(find.text(l.docFilesShareFailed), findsOneWidget);
  });

  testWidgets('⋮ → delete asks first (red), then removes and confirms', (tester) async {
    final store = MemScansStore(scanSamples());
    await _pump(tester, store: store);
    await _menu(tester, 0, l.scannerPageDelete);
    expect(find.text(l.scannerDeleteTitle), findsOneWidget);
    await tester.tap(find.text(l.commonBack));
    await tester.pumpAndSettle();
    expect(store.deleted, isEmpty);
    await _menu(tester, 0, l.scannerPageDelete);
    await tester.tap(find.text(l.scannerPageDelete).last);
    await tester.pumpAndSettle();
    expect(store.deleted, ['20261121-121500-a1b2']);
    expect(find.text('Pasport nusxasi'), findsNothing);
    expect(find.text(l.scannerDeleted), findsOneWidget);
  });

  testWidgets('a failed delete keeps the scan and says so', (tester) async {
    final store = MemScansStore(scanSamples())..failDelete = true;
    await _pump(tester, store: store);
    await _menu(tester, 0, l.scannerPageDelete);
    await tester.tap(find.text(l.scannerPageDelete).last);
    await tester.pumpAndSettle();
    expect(find.text('Pasport nusxasi'), findsOneWidget);
    expect(find.text(l.scannerDeleteFailed), findsOneWidget);
  });

  testWidgets('empty: privacy note and the scan button; no scanner — no button, its own text', (tester) async {
    await _pump(tester, store: MemScansStore());
    expect(find.text(l.scannerEmptyTitle), findsOneWidget);
    expect(find.text(l.scannerHubTips), findsOneWidget);
    expect(find.text(l.scannerPrivacy), findsOneWidget);
    expect(find.byKey(const ValueKey('scan-camera')), findsOneWidget);
    expect(find.text(l.scannerAddGallery), findsNothing, reason: 'Android: the ML Kit scanner has a gallery itself');
  });

  testWidgets('no scanner on this phone: no scan button and a fitting empty text', (tester) async {
    await _pump(tester, store: MemScansStore(), available: false);
    expect(find.byKey(const ValueKey('scan-camera')), findsNothing);
    expect(find.text(l.scannerEmptyNoScanner), findsOneWidget);
  });

  testWidgets('iPhone: "From the gallery" too', (tester) async {
    await _pump(tester, store: MemScansStore(), scanner: FakeDocScanner(gallery: true));
    expect(find.byKey(const ValueKey('scan-camera')), findsOneWidget);
    expect(find.text(l.scannerAddGallery), findsOneWidget);
  });

  testWidgets('a read error shows "Retry" which reloads', (tester) async {
    final store = MemScansStore(scanSamples())..fail = true;
    await _pump(tester, store: store);
    expect(find.text(l.commonRetry), findsOneWidget);
    store.fail = false;
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('Pasport nusxasi'), findsOneWidget);
  });

  testWidgets('"Scan a document" opens the scanner, then the review (from the list); saving adds it here', (
    tester,
  ) async {
    final store = MemScansStore();
    final scanner = FakeDocScanner(replies: [scanPages(2)]);
    final router = await _pump(tester, store: store, scanner: scanner);
    await tester.tap(find.byKey(const ValueKey('scan-camera')));
    await tester.pumpAndSettle();
    expect(scanner.calls.single, (method: 'scanPages', maxPages: 30));
    expect(router.state.uri.toString(), Routes.scanReviewFor(fromList: true));
    expect(find.byType(ScanPageTile), findsNWidgets(2));
    await tester.tap(find.text(l.scannerSavePdf));
    await tester.pumpAndSettle();
    // 2026-11-26: "Qayerga saqlaymiz?" — Skanerlarimga.
    if (find.text(l.shareTargetScans).evaluate().isNotEmpty) {
      await tester.tap(find.text(l.shareTargetScans));
      await tester.pumpAndSettle();
    }
    expect(router.state.uri.path, Routes.scans);
    expect(store.created, hasLength(1));
    expect(find.byType(ScanTile), findsOneWidget, reason: 'the list reloads by itself');
    expect(find.text(l.scannerSaved), findsOneWidget);
    expect(
      find.descendant(of: find.byType(SnackBar), matching: find.text(l.scannerSavedAction)),
      findsNothing,
      reason: 'already here',
    );
  });
}
