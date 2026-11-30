import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_crop_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_page_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_text_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scans_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_filter_strip.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_tile.dart';

import '../../../test_preview/fakes/scanner_edit_fakes.dart';
import '../../../test_preview/fakes/scanner_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// "Hujjatni skanerlash" haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl /
// ru / en × matn ×1 / ×1,3 / ×2: hech narsa kesilmaydi, "…" yo'q, so'z
// bo'linmaydi, yolg'iz "·" qolmaydi; tugmalar ≥ 48 pt. Sarlavha (kamera bilan)
// ham shu o'lchamlarda bir qatorga sig'adi.

class _Job extends ScanJobHolder {
  _Job(this.job);

  final ScanJob? job;

  @override
  ScanJob? build() => job;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(chats: 120, notifications: 7);
}

void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
    if (text.contains('·')) {
      final painter = TextPainter(
        text: p.text,
        textDirection: p.textDirection,
        textScaler: p.textScaler,
        textAlign: p.textAlign,
      )..layout(maxWidth: p.size.width);
      for (final line in painter.computeLineMetrics()) {
        final pos = painter.getPositionForOffset(Offset(1, line.baseline - line.ascent / 2));
        final b = painter.getLineBoundary(pos);
        final s = text.substring(b.start, b.end).trim();
        expect(s.startsWith('·') || s.endsWith('·'), isFalse, reason: '$where: "$text" leaves a lone "·"');
      }
      painter.dispose();
    }
  }
}

void _expectTargets(WidgetTester tester, String where) {
  for (final type in [WideButton, IconButton, OutlinedButton]) {
    for (final e in find.byType(type).evaluate()) {
      final box = e.renderObject! as RenderBox;
      if (!box.attached || !box.hasSize) continue;
      expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: a $type is lower than 48 pt');
      if (type != WideButton) {
        expect(box.size.width, greaterThanOrEqualTo(48), reason: '$where: a $type is narrower than 48 pt');
      }
    }
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  required double width,
  required String lang,
  required double scale,
  List<Override> overrides = const [],
  double height = 1500,
}) async {
  tester.view.physicalSize = Size(width, height) * 3;
  tester.view.devicePixelRatio = 3;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        scaffoldMessengerKey: rootMessengerKey,
        theme: AppTheme.light(),
        locale: previewLocale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

AppLocalizations _l(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(Scaffold).first));

void main() {
  setUp(() => ScanReviewScreen.studio = false);
  tearDown(() => ScanReviewScreen.studio = true);
  setUpAll(loadPreviewFonts);
  setUp(() {
    ScanReviewScreen.debugClock = () => scanPreviewNow;
    ScansScreen.debugClock = () => scanPreviewNow;
  });
  tearDown(() {
    ScanReviewScreen.debugClock = null;
    ScansScreen.debugClock = null;
  });

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        final tag = '$width pt, $lang, text ×$scale';

        testWidgets('review, its sheets and the full-screen page ($tag)', (tester) async {
          addTearDown(tester.view.reset);
          final overrides = [
            ...scannerOverrides(scanner: FakeDocScanner(gallery: true), files: EditScanFiles()),
            // iPhone: «Matn» ham bor — pastki panelda 5 ta asbob (eng tor holat).
            ...scanEditOverrides(reader: FakeScanTextReader()),
            // Birinchi sahifa — galereyadan kesilgan surat (kesishda «Avto» ham bor).
            scanJobProvider.overrideWith(
              () => _Job(
                scanJob(
                  DocScanPages(
                    pages: [
                      DocScanPage(
                        path: '/fake/scan_pages/a/page_01.jpg',
                        width: 1700,
                        height: 2400,
                        bytes: 380 * 1024,
                        original: scanPage(9, width: 2500, height: 1875),
                        corners: const [0.1, 0.1, 0.9, 0.12, 0.92, 0.9, 0.08, 0.88],
                      ),
                      ...scanPages(4, start: 2).pages,
                    ],
                    total: 5,
                  ),
                ),
              ),
            ),
          ];
          await _pump(tester, const ScanReviewScreen(), width: width, lang: lang, scale: scale, overrides: overrides);
          expect(find.byType(ScanPageTile), findsNWidgets(5));
          _expectWhole(tester, 'review');
          _expectTargets(tester, 'review');
          final l = _l(tester);

          await tester.tap(find.byTooltip(l.scannerPageActions).first);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'page menu');
          await tester.tap(find.text(l.scannerView));
          await tester.pumpAndSettle();
          expect(find.byType(ScanPagePreview), findsOneWidget);
          _expectWhole(tester, 'page preview');
          _expectTargets(tester, 'page preview');
          expect(find.text(l.scannerToolText), findsOneWidget);

          // Filtrlar paneli: 5 ta karta bir qatorda, «Hammasiga».
          await tester.tap(find.text(l.scannerToolFilter));
          await tester.pumpAndSettle();
          expect(find.byType(ScanFilterStrip), findsOneWidget);
          _expectWhole(tester, 'filter strip');
          _expectTargets(tester, 'filter strip');
          final all = tester.getRect(
            find.ancestor(of: find.text(l.scannerFilterAll), matching: find.byType(TextButton)),
          );
          expect(all.height, greaterThanOrEqualTo(48), reason: '«Hammasiga» is easy to tap');
          final rows = {
            for (final f in [l.scannerFilterOriginal, l.scannerFilterAuto, l.scannerFilterBright, l.scannerFilterGray])
              tester.getRect(find.text(f)).top.round(),
          };
          expect(rows, hasLength(1), reason: 'the filter cards stay on one row');

          // Kesish ekrani.
          await tester.tap(find.text(l.scannerToolCrop));
          await tester.pumpAndSettle();
          expect(find.byType(ScanCropScreen), findsOneWidget);
          expect(find.text(l.scannerCropAuto), findsOneWidget);
          _expectWhole(tester, 'crop');
          _expectTargets(tester, 'crop');
          await tester.tap(find.byType(CloseButton));
          await tester.pumpAndSettle();

          // Sahifa matni.
          await tester.tap(find.text(l.scannerToolText));
          await tester.pumpAndSettle();
          expect(find.byType(ScanTextScreen), findsOneWidget);
          _expectWhole(tester, 'text');
          _expectTargets(tester, 'text');
          await tester.tap(find.byType(BackButton).last);
          await tester.pumpAndSettle();

          await tester.tap(find.byType(BackButton).last);
          await tester.pumpAndSettle();

          // Ulashish oynasi: PDF yoki rasmlar.
          await tester.tap(find.byTooltip(l.scannerShare));
          await tester.pumpAndSettle();
          expect(find.text(l.scannerShareLead), findsOneWidget);
          _expectWhole(tester, 'share sheet');
          _expectTargets(tester, 'share sheet');
          await tester.tap(find.text(l.commonBack).last);
          await tester.pumpAndSettle();

          await tester.tap(find.text(l.scannerAddPage).last);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'add sheet');
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();

          // Ko'rib chiqish — ilovaning yagona sahifasi: "orqaga" navigator orqali.
          unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).maybePop());
          await tester.pumpAndSettle();
          expect(find.text(l.scannerDiscardTitle), findsOneWidget);
          _expectWhole(tester, 'leave sheet');
          _expectTargets(tester, 'leave sheet');
        });

        testWidgets('"Skanerlarim", its sheets and the empty page ($tag)', (tester) async {
          addTearDown(tester.view.reset);
          final store = MemScansStore(scanSamples());
          await _pump(
            tester,
            const ScansScreen(),
            width: width,
            lang: lang,
            scale: scale,
            overrides: scannerOverrides(store: store, scanner: FakeDocScanner(gallery: true)),
            height: 2400,
          );
          _expectWhole(tester, 'list');
          _expectTargets(tester, 'list');
          final l = _l(tester);
          await tester.tap(find.byTooltip(l.scannerPageActions).first);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'actions');
          await tester.tap(find.text(l.scannerRename));
          await tester.pumpAndSettle();
          _expectWhole(tester, 'rename sheet');
          _expectTargets(tester, 'rename sheet');
          await tester.tap(find.text(l.commonBack));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip(l.scannerPageActions).first);
          await tester.pumpAndSettle();
          await tester.tap(find.text(l.scannerPageDelete).last);
          await tester.pumpAndSettle();
          _expectWhole(tester, 'delete sheet');
          _expectTargets(tester, 'delete sheet');

          await _pump(
            tester,
            const ScansScreen(),
            width: width,
            lang: lang,
            scale: scale,
            overrides: scannerOverrides(store: MemScansStore()),
          );
          _expectWhole(tester, 'empty');
        });

        testWidgets('home header with the camera fits on one line ($tag)', (tester) async {
          addTearDown(tester.view.reset);
          await _pump(
            tester,
            const Scaffold(
              body: SafeArea(
                child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: HomeTopBar()),
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            overrides: [
              ...scannerOverrides(role: 'advokat'),
              badgesProvider.overrideWith(_Badges.new),
            ],
            height: 300,
          );
          expect(find.byIcon(Icons.circle).evaluate(), isEmpty);
          expect(tester.takeException(), isNull);
          _expectTargets(tester, 'header');
          final l = _l(tester);
          final camera = tester.getRect(find.byTooltip(l.scannerTooltip));
          final support = tester.getRect(find.byTooltip(l.commonSupport));
          expect(camera.right, lessThanOrEqualTo(support.left + 0.5));
          expect(camera.top, support.top, reason: 'same row');
        });
      }
    }
  }
}
