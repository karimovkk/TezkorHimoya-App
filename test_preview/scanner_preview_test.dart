// "Hujjatni skanerlash" — CamScanner'dagidek tahrir (2026-11-24): ko'rib
// chiqish, sahifa tahriri (filtrlar — jonli eskizlar, «Hammasiga»), kesish
// (burchaklar, lupa), sahifa matni, ulashish (PDF yoki JPG), "Skanerlarim":
//   flutter test test_preview/scanner_preview_test.dart
//   → build/previews/scanner_*.png (375 × 812 pt, xavfsiz hudud 44/34, haqiqiy
//     shriftlar), scanner_filters_compare.png (5 filtr yonma-yon — haqiqiy
//     tayyorlovchi), scanner_before_after_*.png (eski | yangi) va
//     scanner_sample.pdf (haqiqiy yozuvchi chiqargan PDF).
//
// Sahifalar — telefonda olinganga o'xshash JPEG'lar (sarg'ish qog'oz, notekis
// yorug'lik, soya, stol ustida qiya surat); tayyorlash va jonli eskizlar —
// ilovadagi kodning o'zi. Skaner, ombor va matn o'qish — soxta, tarmoq yo'q.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart';
import 'package:tezkor_himoya_app/core/widgets/home_top_bar.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_renderer.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_live_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scans_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_crop_view.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_tile.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_rename_sheet.dart';

import 'fakes/scanner_edit_fakes.dart';
import 'fakes/scanner_fakes.dart';
import 'preview_harness.dart';

class _Job extends ScanJobHolder {
  _Job(this.job);

  final ScanJob? job;

  @override
  ScanJob? build() => job;
}

class _NoBadges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(chats: 3, notifications: 12);
}

const _phone = Size(375, 812);
late List<DocScanPage> _photos;
late Directory _thumbs;
late Directory _work;

const _ocr = '''IJARA SHARTNOMASI
Toshkent shahri 24.11.2026
Ushbu shartnoma ijaraga beruvchi va ijarachi o'rtasida quyidagilar haqida tuzildi.
1. Ijara muddati: 12 oy, 2026-yil 1-dekabrdan boshlab.
2. Ijara muddati: 11 oy, 2026-yil 1-dekabrdan.
3. Kommunal xizmatlar ijarachi zimmasida.''';

/// iPhone 11 Pro xavfsiz hududi (notch 44, uy chizig'i 34).
void _insets(WidgetTester tester) {
  const insets = FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

List<Override> _overrides({
  ScanJob? job,
  FakeDocScanner? scanner,
  MemScansStore? store,
  ScanRenderer? renderer,
  String role = 'client',
  bool available = true,
}) => [
  ...scannerOverrides(
    scanner: scanner ?? FakeDocScanner(gallery: true),
    store: store,
    files: DiskScanFiles(_work),
    role: role,
    available: available,
  ),
  scanRendererProvider.overrideWithValue(renderer ?? ScanRenderer(inline: true)),
  scanPreviewEngineProvider.overrideWithValue(ScanPreviewEngine(inline: true)),
  scanTextReaderProvider.overrideWithValue(FakeScanTextReader(text: _ocr)),
  scanJobProvider.overrideWith(() => _Job(job)),
  badgesProvider.overrideWith(_NoBadges.new),
];

ScanJob _job({int n = 4, int pending = 0}) {
  final pages = [for (var i = 0; i < n; i++) _photos[i % _photos.length]];
  if (pending > 0) {
    // Hech qachon tugamaydi — varaqlar "yozilmoqda".
    return ScanJob(expected: n + pending, result: Completer<DocScanPages?>().future);
  }
  return ScanJob(
    expected: n,
    result: Future.value(DocScanPages(pages: pages, total: n)),
  );
}

/// Fayl rasmlari (sahifalar, eskizlar) va jonli ko'rinish haqiqiy vaqtda tayyorlanadi — kutib, keyin rasm.
Future<void> _shot(WidgetTester tester, String name, {int rounds = 12}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 80));
  }
  await captureCurrent(tester, name);
}

Future<void> _page(
  WidgetTester tester,
  String name,
  Widget page, {
  required List<Override> overrides,
  String lang = 'uz',
  double textScale = 1,
  bool dark = false,
  Size size = _phone,
}) async {
  _insets(tester);
  await savePreview(tester, name, page, overrides: overrides, lang: lang, textScale: textScale, dark: dark, size: size);
}

/// Ikki PNG yonma-yon (bir xil balandlikka keltirib): chapda — eski, o'ngda — yangi.
Future<void> _beforeAfter(String before, String after, String name) async {
  final a = File('build/previews/$before.png');
  final b = File('build/previews/$after.png');
  if (!a.existsSync() || !b.existsSync()) return;
  final left = img.decodePng(a.readAsBytesSync())!;
  final right = img.decodePng(b.readAsBytesSync())!;
  const h = 1400;
  final l = img.copyResize(left, height: h);
  final r = img.copyResize(right, height: h);
  final out = img.Image(width: l.width + r.width + 60, height: h + 80);
  img.fill(out, color: img.ColorRgb8(236, 238, 242));
  img.compositeImage(out, l, dstX: 20, dstY: 60);
  img.compositeImage(out, r, dstX: l.width + 40, dstY: 60);
  img.drawString(out, 'OLDIN', font: img.arial24, x: 24, y: 18, color: img.ColorRgb8(90, 94, 102));
  img.drawString(out, 'KEYIN', font: img.arial24, x: l.width + 44, y: 18, color: img.ColorRgb8(0, 85, 240));
  File('build/previews/$name.png').writeAsBytesSync(img.encodePng(out));
}

/// Sahifa ochilishi (o'tish animatsiyasi) uchun bir necha kadr.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => ScanReviewScreen.studio = false);
  tearDown(() => ScanReviewScreen.studio = true);
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPreviewFonts();
    _photos = await writeScanPhotoSamples(Directory('build/previews/scanner_assets/photos'));
    _thumbs = Directory('build/previews/scanner_assets/thumbs');
    await writeScanSampleThumbs(_thumbs);
    _work = Directory('build/previews/scanner_assets/work');
    if (_work.existsSync()) _work.deleteSync(recursive: true);
    _work.createSync(recursive: true);
    ScansScreen.debugClock = () => scanPreviewNow;
    ScanReviewScreen.debugClock = () => scanPreviewNow;
  });

  testWidgets('header: camera before support (client, 375)', (tester) async {
    await _page(
      tester,
      'scanner_header_client',
      const Scaffold(
        body: SafeArea(
          child: Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 0), child: HomeTopBar()),
        ),
      ),
      overrides: _overrides(),
      size: const Size(375, 200),
    );
  });

  testWidgets('review: «Avto» pages, header card; the tile menu', (tester) async {
    await _page(tester, 'scanner_review', const ScanReviewScreen(), overrides: _overrides(job: _job()));
    await _shot(tester, 'scanner_review');
    await _beforeAfter('scanner_before_review', 'scanner_review', 'scanner_before_after_review');
    await tester.tap(find.byTooltip(lookupL(tester).scannerPageActions).at(1));
    await captureCurrent(tester, 'scanner_review_page_menu');
  });

  testWidgets('review: pages are still being prepared (spinners)', (tester) async {
    final held = FakeScanRenderer()..hold = Completer<void>();
    await _page(
      tester,
      'scanner_review_working',
      const ScanReviewScreen(),
      overrides: _overrides(job: _job(), renderer: held),
    );
    await _shot(tester, 'scanner_review_working');
  });

  testWidgets('review: pages still being written (skeletons)', (tester) async {
    await _page(
      tester,
      'scanner_review_pending',
      const ScanReviewScreen(),
      overrides: _overrides(job: _job(n: 0, pending: 4)),
    );
  });

  testWidgets('editor: a page, then the live filter cards, «Yorqin», «Oq-qora»', (tester) async {
    await _page(tester, 'scanner_editor_base', const ScanReviewScreen(), overrides: _overrides(job: _job()));
    await _shot(tester, 'scanner_editor_base', rounds: 6);
    final l = lookupL(tester);
    await tester.tap(find.byType(ScanPageTile).at(1));
    await _shot(tester, 'scanner_editor');
    await _beforeAfter('scanner_before_page', 'scanner_editor', 'scanner_before_after_page');
    await tester.tap(find.text(l.scannerToolFilter));
    await _shot(tester, 'scanner_editor_filters', rounds: 20);
    await tester.tap(find.text(l.scannerFilterBright));
    await _shot(tester, 'scanner_editor_bright', rounds: 16);
    await tester.tap(find.text(l.scannerFilterBw));
    await _shot(tester, 'scanner_editor_bw', rounds: 16);
  });

  testWidgets('editor: 320 pt, Russian, text ×1.3 — filter cards scroll on one row', (tester) async {
    await _page(
      tester,
      'scanner_editor_320_ru_base',
      const ScanReviewScreen(),
      overrides: _overrides(job: _job(n: 2)),
      size: const Size(320, 640),
      lang: 'ru',
      textScale: 1.3,
    );
    await _shot(tester, 'scanner_editor_320_ru_base', rounds: 6);
    // Kichik ekranda sahifa pastki panel ostida qolmasin.
    final tile = find.byType(ScanPageTile).first;
    await tester.tapAt(tester.getRect(tile).topCenter + const Offset(0, 40));
    await _frames(tester);
    await tester.tap(find.text(lookupL(tester).scannerToolFilter));
    await _shot(tester, 'scanner_editor_320_ru', rounds: 20);
  });

  testWidgets('editor: dark, Cyrillic', (tester) async {
    await _page(
      tester,
      'scanner_editor_dark_base',
      const ScanReviewScreen(),
      overrides: _overrides(job: _job(n: 3)),
      dark: true,
      lang: 'uz_Cyrl',
    );
    await _shot(tester, 'scanner_review_dark', rounds: 6);
    await tester.tap(find.byType(ScanPageTile).at(2));
    await _frames(tester);
    await tester.tap(find.text(lookupL(tester).scannerToolFilter));
    await _shot(tester, 'scanner_editor_dark', rounds: 20);
  });

  testWidgets('crop: the photo with its found edges, the loupe while dragging, a wrong shape', (tester) async {
    await _page(tester, 'scanner_crop_base', const ScanReviewScreen(), overrides: _overrides(job: _job()));
    await _shot(tester, 'scanner_crop_base', rounds: 6);
    final l = lookupL(tester);
    await tester.tap(find.byType(ScanPageTile).first);
    await _frames(tester);
    await tester.tap(find.text(l.scannerToolCrop));
    await _shot(tester, 'scanner_crop');

    // Chap yuqori burchak ushlangan: lupa chiqadi.
    final box = tester.getRect(find.byType(ScanCropView));
    final area = Rect.fromLTWH(
      ScanCropView.pad,
      ScanCropView.pad,
      box.width - ScanCropView.pad * 2,
      box.height - ScanCropView.pad * 2,
    );
    final photo = _photos.first.original!;
    final map = ScanCropMapping(ScanCropMapping.fit(area, Size(photo.width.toDouble(), photo.height.toDouble()), 0), 0);
    final corner = box.topLeft + map.toView(Offset(_photos.first.corners![0], _photos.first.corners![1]));
    final gesture = await tester.startGesture(corner);
    await tester.pump(const Duration(milliseconds: 60));
    for (var i = 1; i <= 5; i++) {
      await gesture.moveTo(corner + Offset(4.0 * i, 3.0 * i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _shot(tester, 'scanner_crop_loupe', rounds: 4);
    // Burchakni o'ng tomonga — shakl buziladi (qizil, «Qo'llash» nofaol).
    for (var i = 1; i <= 8; i++) {
      await gesture.moveTo(corner + Offset(40.0 * i, 6));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await _shot(tester, 'scanner_crop_invalid', rounds: 4);
  });

  testWidgets('page text (iPhone)', (tester) async {
    await _page(tester, 'scanner_text_base', const ScanReviewScreen(), overrides: _overrides(job: _job(n: 2)));
    await _shot(tester, 'scanner_text_base', rounds: 4);
    await tester.tap(find.byType(ScanPageTile).first);
    await _frames(tester);
    await tester.tap(find.text(lookupL(tester).scannerToolText));
    await _shot(tester, 'scanner_text', rounds: 6);
  });

  testWidgets('page editor: pen strokes, text, watermark (2026-11-24)', (tester) async {
    await _page(tester, 'scanner_edit_base', const ScanReviewScreen(), overrides: _overrides(job: _job(n: 2)));
    await _shot(tester, 'scanner_edit_base', rounds: 4);
    await tester.tap(find.byType(ScanPageTile).first);
    await _frames(tester);
    await _shot(tester, 'scanner_edit_tools', rounds: 4);
    await tester.tap(find.byKey(const ValueKey('scan-tool-edit')));
    await _shot(tester, 'scanner_edit_open', rounds: 12);
    final canvas = find.byKey(const ValueKey('scan-edit-canvas'));
    if (canvas.evaluate().isNotEmpty) {
      final r = tester.getRect(canvas);
      final g = await tester.startGesture(r.topLeft + Offset(r.width * 0.2, r.height * 0.3));
      for (var i = 1; i <= 12; i++) {
        await g.moveTo(r.topLeft + Offset(r.width * (0.2 + i * 0.05), r.height * (0.3 + (i.isEven ? 0.02 : -0.02))));
      }
      await g.up();
      await tester.tap(find.byKey(const ValueKey('scan-edit-tool-marker')));
      await _frames(tester);
      final g2 = await tester.startGesture(r.topLeft + Offset(r.width * 0.15, r.height * 0.5));
      await g2.moveTo(r.topLeft + Offset(r.width * 0.8, r.height * 0.5));
      await g2.up();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('scan-edit-tool-watermark')),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await _frames(tester);
      await tester.tap(find.byKey(const ValueKey('scan-edit-tool-watermark')));
      await _frames(tester);
      await tester.enterText(find.byKey(const ValueKey('scan-wm-text')), 'NUSXA');
      await _frames(tester);
      await _shot(tester, 'scanner_edit_watermark_sheet', rounds: 4);
      await tester.tap(find.byKey(const ValueKey('scan-wm-apply')));
      await _shot(tester, 'scanner_edit_drawn', rounds: 8);
    }
  });

  testWidgets('share: PDF or images (JPG)', (tester) async {
    await _page(tester, 'scanner_share_base', const ScanReviewScreen(), overrides: _overrides(job: _job()));
    await _shot(tester, 'scanner_share_base', rounds: 6);
    await tester.tap(find.byTooltip(lookupL(tester).scannerShare));
    await captureCurrent(tester, 'scanner_share_sheet');
    await tester.tap(find.text(lookupL(tester).scannerShareImages));
    await captureCurrent(tester, 'scanner_share_sheet_images');
  });

  testWidgets('review: "Sahifa qo\'shish" — camera or gallery', (tester) async {
    await _page(tester, 'scanner_review_add', const ScanReviewScreen(), overrides: _overrides(job: _job(n: 2)));
    await _shot(tester, 'scanner_review_add', rounds: 4);
    await tester.tap(find.text(lookupL(tester).scannerAddPage).last);
    await captureCurrent(tester, 'scanner_review_add_sheet');
  });

  testWidgets('review: scanner failed before any page', (tester) async {
    await _page(
      tester,
      'scanner_review_failed',
      const ScanReviewScreen(),
      overrides: _overrides(
        job: ScanJob(expected: 2, result: Future<DocScanPages?>.error(const DocScanException('write'))..ignore()),
      ),
    );
  });

  testWidgets('review: leaving without saving asks first', (tester) async {
    await _page(tester, 'scanner_review_leave_base', const ScanReviewScreen(), overrides: _overrides(job: _job(n: 2)));
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).last).maybePop());
    await captureCurrent(tester, 'scanner_review_leave');
  });

  testWidgets('camera permission sheet', (tester) async {
    await _page(
      tester,
      'scanner_camera_base',
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(onPressed: () => ScanLauncher.showCameraSheet(context), child: const Text('open')),
          ),
        ),
      ),
      overrides: _overrides(),
    );
    await tester.tap(find.text('open'));
    await captureCurrent(tester, 'scanner_camera_sheet');
  });

  testWidgets('"Skanerlarim": list with thumbnails, menu, rename', (tester) async {
    await _page(
      tester,
      'scanner_list',
      const ScansScreen(),
      overrides: _overrides(store: MemScansStore(scanSamples(thumbDir: _thumbs.path))),
    );
    await _shot(tester, 'scanner_list', rounds: 6);
    await tester.tap(find.byTooltip(lookupL(tester).scannerPageActions).first);
    await captureCurrent(tester, 'scanner_list_menu');
    await tester.tap(find.text(lookupL(tester).scannerRename));
    await captureCurrent(tester, 'scanner_list_rename');
  });

  testWidgets('"Skanerlarim": empty, dark', (tester) async {
    await _page(tester, 'scanner_list_empty', const ScansScreen(), overrides: _overrides(), dark: true);
  });

  testWidgets('rename sheet alone', (tester) async {
    await savePreview(
      tester,
      'scanner_rename_sheet',
      const Scaffold(
        body: SingleChildScrollView(child: ScanRenameSheet(current: 'Pasport nusxasi')),
      ),
      overrides: _overrides(),
      size: const Size(375, 420),
    );
  });

  test('filters side by side (the real renderer) and a real PDF from the prepared pages', () async {
    final dir = Directory('build/previews/scanner_assets/compare')..createSync(recursive: true);
    const filters = ScanFilter.values;
    final names = ['Asl', 'Avto', 'Yorqin', 'Kulrang', 'Oq-qora'];
    final sources = [_photos[1], _photos[3]];
    final rows = <List<img.Image>>[];
    final pdfPages = <ScanPdfPage>[];
    for (var r = 0; r < sources.length; r++) {
      final row = <img.Image>[];
      for (var i = 0; i < filters.length; i++) {
        final page = ScanRenderer.renderSync(
          ScanRenderSpec(source: sources[r].path, outPath: '${dir.path}/r${r}_$i.jpg', filter: filters[i]),
        );
        row.add(img.copyResize(img.decodeJpg(File(page.path).readAsBytesSync())!, width: 300));
        if (r == 0) pdfPages.add(ScanPdfPage(path: page.path));
      }
      rows.add(row);
    }
    // Galereya surati: asli va «Avto» bilan kesilgani.
    final g = _photos.first;
    final cropped = ScanRenderer.renderSync(
      ScanRenderSpec(
        source: g.original!.path,
        outPath: '${dir.path}/gallery_auto.jpg',
        quad: g.corners,
        filter: ScanFilter.auto,
      ),
    );
    pdfPages.add(ScanPdfPage(path: cropped.path, turns: 0));
    final h = rows.first.first.height;
    final sheet = img.Image(width: filters.length * 320 + 20, height: (h + 60) * rows.length + 20);
    img.fill(sheet, color: img.ColorRgb8(236, 238, 242));
    for (var r = 0; r < rows.length; r++) {
      for (var i = 0; i < rows[r].length; i++) {
        final x = 20 + i * 320, y = 20 + r * (h + 60);
        img.drawString(sheet, names[i], font: img.arial24, x: x, y: y, color: img.ColorRgb8(28, 30, 38));
        img.compositeImage(sheet, rows[r][i], dstX: x, dstY: y + 34);
      }
    }
    File('build/previews/scanner_filters_compare.png').writeAsBytesSync(img.encodePng(sheet));

    final photo = img.copyResize(img.decodeJpg(File(g.original!.path).readAsBytesSync())!, width: 420);
    final result = img.copyResize(img.decodeJpg(File(cropped.path).readAsBytesSync())!, height: photo.height);
    final pair = img.Image(width: photo.width + result.width + 60, height: photo.height + 80);
    img.fill(pair, color: img.ColorRgb8(236, 238, 242));
    img.drawString(pair, 'Galereyadagi surat', font: img.arial24, x: 20, y: 20, color: img.ColorRgb8(28, 30, 38));
    img.drawString(
      pair,
      'Kesilgan + Avto',
      font: img.arial24,
      x: photo.width + 40,
      y: 20,
      color: img.ColorRgb8(0, 85, 240),
    );
    img.compositeImage(pair, photo, dstX: 20, dstY: 60);
    img.compositeImage(pair, result, dstX: photo.width + 40, dstY: 60);
    File('build/previews/scanner_crop_compare.png').writeAsBytesSync(img.encodePng(pair));

    final size = ScanPdfWriter.write(
      pages: pdfPages,
      outPath: 'build/previews/scanner_sample.pdf',
      title: 'Skan 24.11.2026 12:30 — Ўзбекча',
      created: scanPreviewNow,
    );
    expect(size, greaterThan(1000));
  });
  testWidgets('studio: the photo lands in the middle, sweep, tools rise; pen', (tester) async {
    ScanReviewScreen.studio = true;
    await _page(tester, 'scanner_studio_0', const ScanReviewScreen(), overrides: _overrides(job: _job(n: 1)));
    // Rasm va jonli ko'rinish haqiqiy vaqtda — animatsiya soati yurmaydi.
    for (var i = 0; i < 14; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pump(Duration.zero);
    }
    var n = 1;
    for (final ms in const [200, 700, 350, 350, 1400]) {
      await tester.pump(Duration(milliseconds: ms));
      await captureCurrent(tester, 'scanner_studio_${n++}');
    }
    await tester.tap(find.byKey(const ValueKey('scan-studio-tool-pen')));
    await tester.pumpAndSettle();
    final c = tester.getCenter(find.byKey(const ValueKey('scan-studio-canvas')));
    await tester.dragFrom(c - const Offset(80, 20), const Offset(150, 30));
    await tester.pumpAndSettle();
    await _shot(tester, 'scanner_studio_pen', rounds: 6);
  });

  testWidgets('studio: selected text with corner controls, centre guides; page strip', (tester) async {
    ScanReviewScreen.studio = true;
    await _page(tester, 'scanner_studio_sel_0', const ScanReviewScreen(), overrides: _overrides(job: _job(n: 3)));
    for (var i = 0; i < 14; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pump(Duration.zero);
    }
    await tester.pump(const Duration(seconds: 2));
    final container = ProviderScope.containerOf(tester.element(find.byType(ScanReviewScreen)));
    final key = container.read(scanReviewProvider).pages.first.key;
    container
        .read(scanReviewProvider.notifier)
        .setOverlay(
          key,
          ScanOverlay(
            marks: [ScanTextMark(id: 1, text: 'NUSXA', argb: ScanInks.blue, size: 0.08, cx: 0.32, cy: 0.4)],
          ),
        );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('scan-studio-tool-select')),
      find.byKey(const ValueKey('scan-studio-tools')),
      const Offset(-200, 0),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('scan-studio-tool-select')));
    await tester.pump(const Duration(milliseconds: 300));
    final canvas = tester.getRect(find.byKey(const ValueKey('scan-studio-canvas')));
    final from = Offset(canvas.left + canvas.width * 0.32, canvas.top + canvas.height * 0.4);
    final g = await tester.startGesture(from);
    final to = Offset(canvas.left + canvas.width * 0.49, canvas.top + canvas.height * 0.495);
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _shot(tester, 'scanner_studio_snap', rounds: 4);
    await g.up();
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, 'scanner_studio_selected', rounds: 4);
  });
}

AppLocalizations lookupL(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(Scaffold).first));
