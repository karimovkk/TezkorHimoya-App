import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/studio/scan_studio.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_filter_strip.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_tile.dart';

import '../../../test_preview/fakes/scanner_edit_fakes.dart';
import '../../../test_preview/fakes/scanner_fakes.dart';

class _Job extends ScanJobHolder {
  _Job(this.job);

  final ScanJob? job;

  @override
  ScanJob? build() => job;
}

late AppLocalizations l;

/// Haqiqiy router: "/" — bosh sahifa (tugma bilan), ko'rib chiqish va "Skanerlarim".
Future<GoRouter> _pump(
  WidgetTester tester, {
  ScanJob? job,
  FakeDocScanner? scanner,
  MemScansStore? store,
  EditScanFiles? files,
  FakeScanPdfBuilder? builder,
  FakeScanRenderer? renderer,
  FakeScanTextReader? reader,
  bool fromList = false,
  bool settle = true,
  Size size = const Size(393, 852),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => context.push(Routes.scanReviewFor(fromList: fromList)),
              child: const Text('home'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: Routes.scanReview,
        builder: (_, s) => ScanReviewScreen(fromList: s.uri.queryParameters['from'] == 'list'),
      ),
      GoRoute(
        path: Routes.scans,
        builder: (_, _) => const Scaffold(body: Text('scans page')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...scannerOverrides(
          scanner: scanner ?? FakeDocScanner(),
          store: store,
          files: files ?? EditScanFiles(),
          builder: builder,
        ),
        ...scanEditOverrides(renderer: renderer, reader: reader),
        scanJobProvider.overrideWith(() => _Job(job)),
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
  await tester.tap(find.text('home'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Skelet to'lqini tinmaydi — bir necha kadr.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  return router;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ScanReviewScreen, skipOffstage: false)));

void main() {
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => ScanReviewScreen.debugClock = () => scanPreviewNow);
  tearDown(() => ScanReviewScreen.debugClock = null);

  Finder tool(StudioTool t) => find.byKey(ValueKey('scan-studio-tool-${t.name}'));

  testWidgets('after the camera the page lands straight in the studio with every tool', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    expect(find.byType(ScanStudio), findsOneWidget);
    expect(find.byType(ScanPageTile), findsNothing, reason: 'no page grid in between');
    expect(find.byKey(const ValueKey('scan-studio-canvas')), findsOneWidget);
    expect(find.byType(ScanFilterStrip), findsOneWidget, reason: 'filters are open first');
    for (final t in [StudioTool.filter, StudioTool.crop, StudioTool.rotate, StudioTool.pen]) {
      expect(tool(t), findsOneWidget);
    }
    final save = tester.widget<FilledButton>(find.byKey(const ValueKey('scan-studio-save')));
    expect(save.onPressed, isNotNull);
  });

  testWidgets('pen draws on the page right away; undo takes it back', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    await tester.tap(tool(StudioTool.pen));
    await tester.pumpAndSettle();
    final canvas = find.byKey(const ValueKey('scan-studio-canvas'));
    final c = tester.getCenter(canvas);
    await tester.dragFrom(c, const Offset(60, 40));
    await tester.pumpAndSettle();
    final page = _container(tester).read(scanReviewProvider).pages.single;
    expect(page.edit.overlay.marks, hasLength(1));
    await tester.tap(find.byTooltip(l.scannerEditorUndo));
    await tester.pumpAndSettle();
    expect(_container(tester).read(scanReviewProvider).pages.single.edit.overlay.marks, isEmpty);
  });

  testWidgets('rotate turns the page in place', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    await tester.tap(tool(StudioTool.rotate));
    await tester.pumpAndSettle();
    expect(_container(tester).read(scanReviewProvider).pages.single.turns, 1);
  });

  testWidgets('"All pages" shows the document; a page opens back in the studio', (tester) async {
    await _pump(tester, job: scanJob(scanPages(3)));
    expect(find.text(l.scannerPageCounter(1, 3)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('scan-studio-pages')));
    await tester.pumpAndSettle();
    expect(find.byType(ScanStudio), findsNothing);
    expect(find.byType(ScanPageTile), findsNWidgets(3));
    await tester.tap(find.byType(ScanPageTile).at(1));
    await tester.pumpAndSettle();
    expect(find.byType(ScanStudio), findsOneWidget);
    expect(find.text(l.scannerPageCounter(2, 3)), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('studio fits at ${size.width} pt, text ×$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, job: scanJob(scanPages(2)), size: size);
        expect(tester.takeException(), isNull);
        await tester.tap(tool(StudioTool.pen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(tool(StudioTool.filter));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  /// Sahifaga matn qo'yiladi va "Tanlash" bilan tanlanadi.
  Future<int> placeText(WidgetTester tester, {double cx = 0.3, double cy = 0.3}) async {
    final key = _container(tester).read(scanReviewProvider).pages.first.key;
    _container(tester)
        .read(scanReviewProvider.notifier)
        .setOverlay(
          key,
          ScanOverlay(
            marks: [ScanTextMark(id: 1, text: 'NUSXA', argb: ScanInks.blue, size: 0.06, cx: cx, cy: cy)],
          ),
        );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      tool(StudioTool.select),
      find.byKey(const ValueKey('scan-studio-tools')),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(tool(StudioTool.select));
    await tester.pumpAndSettle();
    final canvas = tester.getRect(find.byKey(const ValueKey('scan-studio-canvas')));
    await tester.tapAt(Offset(canvas.left + canvas.width * cx, canvas.top + canvas.height * cy));
    await tester.pumpAndSettle();
    return key;
  }

  testWidgets('selected item shows corner controls; × deletes it', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    final key = await placeText(tester);
    expect(find.byKey(const ValueKey('scan-studio-mark-delete')), findsOneWidget);
    expect(find.byKey(const ValueKey('scan-studio-mark-resize')), findsOneWidget);
    expect(find.byKey(const ValueKey('scan-studio-mark-rotate')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('scan-studio-mark-delete')));
    await tester.pumpAndSettle();
    expect(_container(tester).read(scanReviewProvider).pageOf(key)!.edit.overlay.marks, isEmpty);
  });

  testWidgets('dragging near the middle snaps on x and y', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    final key = await placeText(tester, cx: 0.3, cy: 0.3);
    final canvas = tester.getRect(find.byKey(const ValueKey('scan-studio-canvas')));
    final from = Offset(canvas.left + canvas.width * 0.3, canvas.top + canvas.height * 0.3);
    // 0.3 → 0.49 (o'rtaga 0.01 qoladi) — yopishadi.
    final to = Offset(canvas.left + canvas.width * 0.49, canvas.top + canvas.height * 0.492);
    final g = await tester.startGesture(from);
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    final m = _container(tester).read(scanReviewProvider).pageOf(key)!.edit.overlay.marks.single as ScanTextMark;
    expect(m.cx, closeTo(0.5, 1e-9));
    expect(m.cy, closeTo(0.5, 1e-9));
  });

  testWidgets('each page has its own menu; its action changes only that page', (tester) async {
    await _pump(tester, job: scanJob(scanPages(3)));
    final pages = _container(tester).read(scanReviewProvider).pages;
    await tester.longPress(find.byKey(ValueKey('scan-studio-page-${pages[1].key}')));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerPageTitle(2)), findsOneWidget);
    await tester.tap(find.text(l.scannerPageRotate).last);
    await tester.pumpAndSettle();
    expect([for (final p in _container(tester).read(scanReviewProvider).pages) p.turns], [0, 1, 0]);
    expect(find.text(l.scannerPageCounter(2, 3)), findsOneWidget, reason: "o'sha sahifaga o'tildi");
  });

  testWidgets('dragging the corner handle enlarges the item; the rotate handle turns it', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    final key = await placeText(tester, cx: 0.4, cy: 0.4);
    ScanTextMark mark() =>
        _container(tester).read(scanReviewProvider).pageOf(key)!.edit.overlay.marks.single as ScanTextMark;
    final before = mark().angle;
    await tester.drag(find.byKey(const ValueKey('scan-studio-mark-rotate')), const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(mark().angle, isNot(closeTo(before, 1e-6)), reason: 'burildi');
    final resize = find.byKey(const ValueKey('scan-studio-mark-resize'));
    await tester.drag(resize, const Offset(60, 40));
    await tester.pumpAndSettle();
    expect(mark().size, greaterThan(0.06), reason: 'kattalashdi');
  });
}
