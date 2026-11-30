import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_crop_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_page_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_text_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_add_tile.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_crop_view.dart';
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

List<int> _turns(WidgetTester tester) => [for (final p in _container(tester).read(scanReviewProvider).pages) p.turns];

void main() {
  setUp(() => ScanReviewScreen.studio = false);
  tearDown(() => ScanReviewScreen.studio = true);
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));
  setUp(() => ScanReviewScreen.debugClock = () => scanPreviewNow);
  tearDown(() => ScanReviewScreen.debugClock = null);

  testWidgets('pages from the scanner, default name, count and size, the add tile', (tester) async {
    await _pump(tester, job: scanJob(scanPages(4)));
    expect(find.text(l.scannerReviewTitle), findsOneWidget);
    expect(find.byType(ScanPageTile), findsNWidgets(4));
    expect(find.byType(ScanAddTile), findsOneWidget);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, 'Skan 21.11.2026 17:30');
    expect(find.textContaining(l.scannerPages(4)), findsOneWidget);
    expect(find.textContaining('MB'), findsOneWidget);
    expect(find.text(l.scannerEditHint), findsOneWidget);
  });

  testWidgets('while the scanner is still writing: skeletons, export buttons wait', (tester) async {
    final gate = Completer<void>();
    await _pump(tester, job: scanJob(scanPages(3), hold: gate.future), settle: false);
    expect(find.byType(ScanPageTile), findsNWidgets(3), reason: 'three skeleton tiles');
    expect(find.text('1'), findsNothing);
    final save = tester.widget<FilledButton>(
      find.ancestor(of: find.text(l.scannerSavePdf), matching: find.byType(FilledButton)),
    );
    expect(save.onPressed, isNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('⋮ → rotate turns the page; delete shows "Undo" which brings it back', (tester) async {
    await _pump(tester, job: scanJob(scanPages(3)));
    await tester.tap(find.byTooltip(l.scannerPageActions).at(1));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerPageTitle(2)), findsOneWidget);
    await tester.tap(find.text(l.scannerPageRotate));
    await tester.pumpAndSettle();
    expect(_turns(tester), [0, 1, 0]);

    await tester.tap(find.byTooltip(l.scannerPageActions).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerPageDelete));
    await tester.pumpAndSettle();
    expect(find.byType(ScanPageTile), findsNWidgets(2));
    expect(find.text(l.scannerPageDeleted(1)), findsOneWidget);
    await tester.tap(find.text(l.scannerUndo));
    await tester.pumpAndSettle();
    expect(find.byType(ScanPageTile), findsNWidgets(3));
    expect(_turns(tester), [0, 1, 0], reason: 'page 1 is back in its place, page 2 keeps its turn');
  });

  testWidgets('long-press drag moves a page; screen readers get "move earlier / later"', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, job: scanJob(scanPages(3)));
    final first = _container(tester).read(scanReviewProvider).pages.first.key;
    final from = tester.getCenter(find.byType(ScanPageTile).first);
    final to = tester.getCenter(find.byType(ScanPageTile).at(2));
    final gesture = await tester.startGesture(from);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final keys = [for (final p in _container(tester).read(scanReviewProvider).pages) p.key];
    expect(keys.last, first, reason: 'the first page is now the third');

    final node = tester.getSemantics(find.byType(ScanPageTile).first);
    final actions = node.getSemanticsData().customSemanticsActionIds ?? const [];
    final labels = [for (final id in actions) CustomSemanticsAction.getAction(id)!.label];
    expect(labels, [l.scannerPageMoveLater], reason: 'the first page can only move later');
    handle.dispose();
  });

  testWidgets('a page full screen: counter, rotate, delete the last one closes it', (tester) async {
    await _pump(tester, job: scanJob(scanPages(2)));
    await tester.tap(find.byType(ScanPageTile).first);
    await tester.pumpAndSettle();
    expect(find.byType(ScanPagePreview), findsOneWidget);
    expect(find.text(l.scannerPageCounter(1, 2)), findsOneWidget);
    await tester.tap(find.text(l.scannerPageRotate));
    await tester.pumpAndSettle();
    expect(_turns(tester), [1, 0]);
    await tester.tap(find.text(l.scannerPageDelete));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerPageCounter(1, 1)), findsOneWidget, reason: 'moved on to the next page');
    await tester.tap(find.text(l.scannerPageDelete));
    await tester.pumpAndSettle();
    expect(find.byType(ScanPagePreview), findsNothing, reason: 'no page left — the preview closes');
    expect(find.text(l.scannerEmptyReviewTitle), findsOneWidget);
  });

  testWidgets('"Add page" (Android — the ML Kit scanner has its own gallery): room left is asked', (tester) async {
    final scanner = FakeDocScanner(replies: [scanPages(2, start: 3, dir: '/fake/scan_pages/b')]);
    await _pump(tester, job: scanJob(scanPages(2)), scanner: scanner);
    await tester.tap(find.byType(ScanAddTile));
    await tester.pumpAndSettle();
    expect(scanner.calls.single, (method: 'scanPages', maxPages: 28));
    expect(find.byType(ScanPageTile), findsNWidgets(4));
  });

  testWidgets('"Add page" on iPhone offers camera or gallery', (tester) async {
    final scanner = FakeDocScanner(gallery: true, replies: [scanPages(1, start: 3)]);
    await _pump(tester, job: scanJob(scanPages(2)), scanner: scanner);
    await tester.tap(find.byType(ScanAddTile));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerAddCamera), findsOneWidget);
    expect(find.text(l.scannerAddGallery), findsOneWidget);
    await tester.tap(find.text(l.scannerAddCamera));
    await tester.pumpAndSettle();
    expect(scanner.calls.single.method, 'scanPages');
    expect(find.byType(ScanPageTile), findsNWidgets(3));
  });

  testWidgets('camera access denied while adding: the settings sheet', (tester) async {
    final scanner = FakeDocScanner(replies: [const DocScanException('camera_denied')]);
    await _pump(tester, job: scanJob(scanPages(1)), scanner: scanner);
    await tester.tap(find.byType(ScanAddTile));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerCameraTitle), findsOneWidget);
    await tester.tap(find.text(l.scannerOpenSettings));
    await tester.pumpAndSettle();
    expect(scanner.settingsOpened, 1);
    expect(find.byType(ScanPageTile), findsOneWidget, reason: 'pages stay');
  });

  testWidgets('"PDF saqlash": typed name, pages in order; the page closes; the snack links to "Skanerlarim"', (
    tester,
  ) async {
    final store = MemScansStore();
    final builder = FakeScanPdfBuilder();
    final router = await _pump(tester, job: scanJob(scanPages(3)), store: store, builder: builder);
    await tester.enterText(find.byType(EditableText), '  Ijara   shartnomasi ');
    await tester.tap(find.text(l.scannerSavePdf));
    await tester.pumpAndSettle();
    // 2026-11-26: "Qayerga saqlaymiz?" — Skanerlarimga.
    if (find.text(l.shareTargetScans).evaluate().isNotEmpty) {
      await tester.tap(find.text(l.shareTargetScans));
      await tester.pumpAndSettle();
    }
    expect(store.created.single, (name: 'Ijara shartnomasi', pages: 3));
    expect(builder.builds.single.title, 'Ijara shartnomasi');
    expect(find.byType(ScanReviewScreen), findsNothing);
    expect(find.text(l.scannerSaved), findsOneWidget);
    await tester.tap(find.text(l.scannerSavedAction));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.scans);
  });

  testWidgets('saved from "Skanerlarim": no link in the snack (the list is right below)', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)), fromList: true);
    await tester.tap(find.text(l.scannerSavePdf));
    await tester.pumpAndSettle();
    // 2026-11-26: "Qayerga saqlaymiz?" — Skanerlarimga.
    if (find.text(l.shareTargetScans).evaluate().isNotEmpty) {
      await tester.tap(find.text(l.shareTargetScans));
      await tester.pumpAndSettle();
    }
    expect(find.text(l.scannerSaved), findsOneWidget);
    expect(find.text(l.scannerSavedAction), findsNothing);
  });

  testWidgets('a failed save keeps the page and says why', (tester) async {
    final store = MemScansStore()..failCreate = true;
    await _pump(tester, job: scanJob(scanPages(1)), store: store);
    await tester.tap(find.text(l.scannerSavePdf));
    await tester.pumpAndSettle();
    // 2026-11-26: "Qayerga saqlaymiz?" — Skanerlarimga.
    if (find.text(l.shareTargetScans).evaluate().isNotEmpty) {
      await tester.tap(find.text(l.shareTargetScans));
      await tester.pumpAndSettle();
    }
    expect(find.byType(ScanReviewScreen), findsOneWidget);
    expect(find.text(l.scannerSaveFailed), findsOneWidget);
  });

  Future<void> shareAs(WidgetTester tester, String format) async {
    await tester.tap(find.byTooltip(l.scannerShare));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerShareLead), findsOneWidget);
    await tester.tap(find.text(format));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, l.scannerShare));
    await tester.pumpAndSettle();
  }

  testWidgets('view and share (PDF) build the PDF with the file name of the title', (tester) async {
    final files = EditScanFiles();
    await _pump(tester, job: scanJob(scanPages(2)), files: files);
    await tester.tap(find.byTooltip(l.scannerView));
    await tester.pumpAndSettle();
    expect(files.viewed.single.title, 'Skan 21.11.2026 17:30');
    expect(files.viewed.single.fileName, 'Skan 21.11.2026 17-30.pdf');
    await shareAs(tester, l.scannerSharePdf);
    expect(files.shared.single.fileName, 'Skan 21.11.2026 17-30.pdf');
    files.ok = false;
    await shareAs(tester, l.scannerSharePdf);
    expect(find.text(l.docFilesShareFailed), findsOneWidget);
  });

  testWidgets('share as images (JPG): one file per page, named after the title', (tester) async {
    final files = EditScanFiles();
    await _pump(tester, job: scanJob(scanPages(2)), files: files);
    await tester.tap(find.byTooltip(l.scannerShare));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerShareImagesHint(2)), findsOneWidget);
    await tester.tap(find.text(l.scannerShareImages));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, l.scannerShare));
    await tester.pumpAndSettle();
    expect(files.sharedImages.single, [
      '/fake/share/0/Skan 21.11.2026 17-30 1.jpg',
      '/fake/share/0/Skan 21.11.2026 17-30 2.jpg',
    ]);
    expect(files.shared, isEmpty, reason: 'no PDF this time');
  });

  testWidgets('the page editor: «Filtr» opens live filter cards; a choice changes the page; «Hammasiga»', (
    tester,
  ) async {
    final renderer = FakeScanRenderer();
    await _pump(tester, job: scanJob(scanPages(3)), renderer: renderer);
    final container = _container(tester);
    expect(container.read(scanReviewProvider).pages.map((p) => p.edit.filter), everyElement(ScanFilter.auto));
    await tester.tap(find.byType(ScanPageTile).at(1));
    await tester.pumpAndSettle();
    expect(find.byType(ScanFilterStrip), findsNothing);
    await tester.tap(find.text(l.scannerToolFilter));
    await tester.pumpAndSettle();
    expect(find.byType(ScanFilterStrip), findsOneWidget);
    for (final f in [
      l.scannerFilterOriginal,
      l.scannerFilterAuto,
      l.scannerFilterBright,
      l.scannerFilterGray,
      l.scannerFilterBw,
    ]) {
      expect(find.text(f), findsOneWidget);
    }
    final selected = tester.getSemantics(find.bySemanticsLabel(l.scannerFilterAuto));
    expect(selected.flagsCollection.isSelected, Tristate.isTrue);

    await tester.tap(find.text(l.scannerFilterBw));
    await tester.pumpAndSettle();
    final pages = container.read(scanReviewProvider).pages;
    expect(pages[1].edit.filter, ScanFilter.bw);
    expect(pages[0].edit.filter, ScanFilter.auto);
    expect(renderer.specs.last.filter, ScanFilter.bw);
    expect(pages[1].ready, isTrue);

    await tester.tap(find.text(l.scannerFilterAll));
    await tester.pumpAndSettle();
    expect(container.read(scanReviewProvider).pages.map((p) => p.edit.filter), everyElement(ScanFilter.bw));
    expect(find.text(l.scannerFilterAllDone), findsOneWidget);
    final all = tester.widget<TextButton>(
      find.ancestor(of: find.text(l.scannerFilterAll), matching: find.byType(TextButton)),
    );
    expect(all.onPressed, isNull, reason: 'every page already has it');

    // Panel yopiladi (asbob — pastki paneldagi oxirgi "Filtr"; birinchisi — kartalar sarlavhasi).
    await tester.tap(find.text(l.scannerToolFilter).last);
    await tester.pumpAndSettle();
    expect(find.byType(ScanFilterStrip), findsNothing);
  });

  testWidgets('⋮ → «Filtr» opens the editor with the filter cards; «Kesish» opens the crop screen', (tester) async {
    await _pump(tester, job: scanJob(scanPages(2)));
    await tester.tap(find.byTooltip(l.scannerPageActions).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerToolFilter));
    await tester.pumpAndSettle();
    expect(find.byType(ScanPagePreview), findsOneWidget);
    expect(find.byType(ScanFilterStrip), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l.scannerPageActions).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerToolCrop));
    await tester.pumpAndSettle();
    expect(find.byType(ScanCropScreen), findsOneWidget);
  });

  testWidgets('crop: drag a corner and apply — the page is cropped from its photo; × keeps it as it was', (
    tester,
  ) async {
    final original = DocScanPage(path: '/fake/scan_pages/g/page_01_original.jpg', width: 1875, height: 2500, bytes: 1);
    final renderer = FakeScanRenderer();
    final job = scanJob(
      DocScanPages(
        pages: [
          DocScanPage(
            path: '/fake/scan_pages/g/page_01.jpg',
            width: 1700,
            height: 2300,
            bytes: 1,
            original: original,
            corners: const [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9],
          ),
        ],
        total: 1,
      ),
    );
    await _pump(tester, job: job, renderer: renderer);
    final container = _container(tester);
    await tester.tap(find.byType(ScanPageTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerToolCrop));
    await tester.pumpAndSettle();
    expect(find.byType(ScanCropScreen), findsOneWidget);
    expect(find.text(l.scannerCropAuto), findsOneWidget, reason: 'the photo has found edges');

    // × — hech narsa o'zgarmaydi.
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(container.read(scanReviewProvider).pages.single.edit.crop, isNull);

    await tester.tap(find.text(l.scannerToolCrop));
    await tester.pumpAndSettle();
    // Chap yuqori burchakni ichkariga surish.
    final view = find.byType(ScanCropView);
    final box = tester.getRect(view);
    final area = Rect.fromLTWH(
      ScanCropView.pad,
      ScanCropView.pad,
      box.width - ScanCropView.pad * 2,
      box.height - ScanCropView.pad * 2,
    );
    final map = ScanCropMapping(ScanCropMapping.fit(area, const Size(1875, 2500), 0), 0);
    final start = box.topLeft + map.toView(const Offset(0.1, 0.1));
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 6; i++) {
      await gesture.moveTo(start + Offset(5.0 * i, 4.0 * i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerCropApply));
    await tester.pumpAndSettle();
    final page = container.read(scanReviewProvider).pages.single;
    expect(page.edit.crop, isNotNull);
    expect(page.edit.crop!.tl.dx, greaterThan(0.12));
    expect(page.edit.crop!.tr, const Offset(0.9, 0.1));
    expect(renderer.specs.last.source, original.path);
    expect(renderer.specs.last.quad, page.edit.crop!.toList());

    // «To'liq» — butun surat.
    await tester.tap(find.text(l.scannerToolCrop));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerCropFull));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerCropApply));
    await tester.pumpAndSettle();
    expect(container.read(scanReviewProvider).pages.single.edit.crop, ScanQuad.full);
  });

  testWidgets('«Matn» (iPhone): the page text, copy and share; hidden without a reader', (tester) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text']);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final reader = FakeScanTextReader();
    final files = EditScanFiles();
    await _pump(tester, job: scanJob(scanPages(2)), reader: reader, files: files);
    final container = _container(tester);
    container.read(scanReviewProvider.notifier).rotate(container.read(scanReviewProvider).pages.first.key);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ScanPageTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerToolText));
    await tester.pumpAndSettle();
    expect(find.byType(ScanTextScreen), findsOneWidget);
    expect(reader.reads.single.turns, 1, reason: 'the text is read the way the page is turned');
    expect(find.text('Ijara shartnomasi\nToshkent shahri'), findsOneWidget);
    await tester.tap(find.text(l.scannerTextCopy));
    await tester.pumpAndSettle();
    expect(copied.single, 'Ijara shartnomasi\nToshkent shahri');
    expect(find.text(l.scannerTextCopied), findsOneWidget);
    await tester.tap(find.byTooltip(l.scannerShare));
    await tester.pumpAndSettle();
    expect(files.sharedTexts.single, 'Ijara shartnomasi\nToshkent shahri');

    // Matn yo'q va xato.
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    reader.text = '';
    await tester.tap(find.text(l.scannerToolText));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerTextEmpty), findsOneWidget);
    expect(find.text(l.scannerTextCopy), findsNothing);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    reader.error = const FormatException('x');
    await tester.tap(find.text(l.scannerToolText));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerTextFailed), findsOneWidget);
    reader
      ..error = null
      ..text = 'Qayta';
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('Qayta'), findsOneWidget);
  });

  testWidgets('without the text reader (Android) there is no «Matn» tool', (tester) async {
    await _pump(tester, job: scanJob(scanPages(1)));
    await tester.tap(find.byType(ScanPageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(l.scannerToolCrop), findsOneWidget);
    expect(find.text(l.scannerToolText), findsNothing);
  });

  testWidgets('a page still being prepared shows a small spinner; saving waits for it', (tester) async {
    final renderer = FakeScanRenderer()..hold = Completer<void>();
    final store = MemScansStore();
    await _pump(tester, job: scanJob(scanPages(1)), renderer: renderer, store: store, settle: false);
    expect(_container(tester).read(scanReviewProvider).processing, 1);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.tap(find.text(l.scannerSavePdf));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (find.text(l.shareTargetScans).evaluate().isNotEmpty) await tester.tap(find.text(l.shareTargetScans));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(store.created, isEmpty, reason: 'waits for the «Avto» page');
    renderer.hold!.complete();
    renderer.hold = null;
    await tester.pumpAndSettle();
    expect(store.created.single.pages, 1);
  });

  testWidgets('leaving with unsaved pages asks; "Leave without saving" closes', (tester) async {
    await _pump(tester, job: scanJob(scanPages(2)));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(l.scannerDiscardTitle), findsOneWidget);
    await tester.tap(find.text(l.scannerKeep));
    await tester.pumpAndSettle();
    expect(find.byType(ScanReviewScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scannerDiscard));
    await tester.pumpAndSettle();
    expect(find.byType(ScanReviewScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('no pages came (scanner failed): the reason and "Scan a document" again', (tester) async {
    final scanner = FakeDocScanner(replies: [scanPages(1)]);
    await _pump(
      tester,
      job: ScanJob(expected: 2, result: Future<DocScanPages?>.error(const DocScanException('write'))..ignore()),
      scanner: scanner,
    );
    expect(find.text(l.scannerWriteFailed), findsOneWidget);
    await tester.tap(find.text(l.scannerNew));
    await tester.pumpAndSettle();
    expect(find.byType(ScanPageTile), findsOneWidget);
    // Sahifasiz — chiqishda so'ralmaydi.
  });

  testWidgets('without pages leaving is not asked', (tester) async {
    await _pump(tester, job: ScanJob(expected: 1, result: Future.value(null)));
    expect(find.text(l.scannerEmptyReviewTitle), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
