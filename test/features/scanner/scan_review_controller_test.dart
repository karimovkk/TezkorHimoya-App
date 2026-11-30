import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scans_revision.dart';

import '../../../test_preview/fakes/scanner_edit_fakes.dart';
import '../../../test_preview/fakes/scanner_fakes.dart';

import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_options.dart';

void main() {
  late FakeDocScanner scanner;
  late EditScanFiles files;
  late FakeScanPdfBuilder builder;
  late MemScansStore store;
  late FakeScanGallery gallery;
  late FakeScanRenderer renderer;
  late ProviderContainer container;
  late ProviderSubscription<ScanReviewState> sub;

  ScanReviewState state() => container.read(scanReviewProvider);
  ScanReviewController ctrl() => container.read(scanReviewProvider.notifier);

  /// Skaner varaqlari tartibda (tahrir natijasi emas).
  List<String> paths() => [for (final p in state().pages) p.scan.path];

  setUp(() {
    scanner = FakeDocScanner(gallery: true);
    files = EditScanFiles();
    builder = FakeScanPdfBuilder();
    store = MemScansStore();
    gallery = FakeScanGallery();
    renderer = FakeScanRenderer();
    container = ProviderContainer(
      overrides: [
        ...scannerOverrides(scanner: scanner, files: files, builder: builder, store: store, gallery: gallery),
        ...scanEditOverrides(renderer: renderer),
      ],
    );
    // autoDispose: tinglovchi bo'lmasa yopilib qoladi.
    sub = container.listen(scanReviewProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a job: skeletons first, then the pages; pending clears', () async {
    final gate = Completer<void>();
    ctrl().attach(scanJob(scanPages(3), hold: gate.future));
    expect(state().pending, 3);
    expect(state().pages, isEmpty);
    gate.complete();
    await settle();
    await settle();
    expect(state().pending, 0);
    expect(paths(), [
      '/fake/scan_pages/a/page_01.jpg',
      '/fake/scan_pages/a/page_02.jpg',
      '/fake/scan_pages/a/page_03.jpg',
    ]);
    expect(state().revision, 4, reason: 'the pages arrived (1) and each «Avto» version is ready (3)');
    expect(state().estimateBytes, greaterThan(3 * 300 * 1024), reason: 'the size of the prepared pages');
  });

  test('a failed job with no pages shows its reason; a cancelled one just stops waiting', () async {
    ctrl().attach(ScanJob(expected: 2, result: Future.error(const DocScanException('write'))));
    await settle();
    expect(state().pending, 0);
    expect(state().failure?.code, 'write');
    expect(state().notice, isNull);

    final c2 = ProviderContainer(
      overrides: [
        ...scannerOverrides(files: files),
        ...scanEditOverrides(),
      ],
    );
    addTearDown(c2.dispose);
    c2.listen(scanReviewProvider, (_, _) {});
    c2.read(scanReviewProvider.notifier).attach(ScanJob(expected: 1, result: Future.value(null)));
    await settle();
    expect(c2.read(scanReviewProvider).pending, 0);
    expect(c2.read(scanReviewProvider).failure, isNull);
  });

  test('move, rotate (wraps), remove and undo back into the same place', () async {
    ctrl().attach(scanJob(scanPages(4)));
    await settle();
    ctrl().move(0, 2);
    expect(paths().map((p) => p.substring(p.length - 6)), ['02.jpg', '03.jpg', '01.jpg', '04.jpg']);
    final key = state().pages[1].key;
    for (var i = 0; i < 5; i++) {
      ctrl().rotate(key);
    }
    expect(state().pages[1].turns, 1);
    expect(state().pages[1].pdf.turns, 1);

    final rev = state().revision;
    final removed = ctrl().remove(key)!;
    expect(removed.index, 1);
    expect(removed.number, 2);
    expect(state().count, 3);
    expect(state().revision, greaterThan(rev));
    expect(files.discarded, isEmpty, reason: 'the file waits for "Undo" until the page closes');
    ctrl().undo(removed);
    expect(state().pages[1].key, key);
    expect(state().pages[1].turns, 1, reason: 'the turn is kept');
    ctrl().undo(removed);
    expect(state().count, 4, reason: 'undo twice does not duplicate');
    expect(ctrl().remove(99999), isNull);
  });

  test('add from the camera: room left is passed, "captured" shows skeletons, pages are appended', () async {
    ctrl().attach(scanJob(scanPages(28)));
    await settle();
    scanner.replies.add(scanPages(2, start: 29, dir: '/fake/scan_pages/b'));
    final adding = ctrl().addFromCamera();
    expect(state().task, ReviewTask.adding);
    await adding;
    expect(scanner.calls.last, (method: 'scanPages', maxPages: 2));
    expect(state().count, 30);
    expect(state().full, isTrue);
    expect(state().canAdd, isFalse);
    // To'lgan — boshqa qo'shish so'ralmaydi.
    await ctrl().addFromCamera();
    expect(scanner.calls.where((c) => c.method == 'scanPages'), hasLength(1));
  });

  test('more than 30 pages: the rest is dropped, deleted and told once', () async {
    ctrl().attach(scanJob(scanPages(29)));
    await settle();
    scanner.replies.add(scanPages(3, start: 30, dir: '/fake/scan_pages/c'));
    await ctrl().addFromCamera();
    expect(state().count, 30);
    expect(state().notice?.kind, ReviewNoticeKind.dropped);
    expect(files.discarded, ['/fake/scan_pages/c/page_31.jpg', '/fake/scan_pages/c/page_32.jpg']);

    // VisionKit'da chegara yo'q — native qism ortig'ini olmaydi va `total` bilan aytadi.
    final c2 = ProviderContainer(
      overrides: [
        ...scannerOverrides(files: EditScanFiles()),
        ...scanEditOverrides(),
      ],
    );
    addTearDown(c2.dispose);
    c2.listen(scanReviewProvider, (_, _) {});
    c2.read(scanReviewProvider.notifier).attach(scanJob(scanPages(30, total: 34)));
    await settle();
    expect(c2.read(scanReviewProvider).notice?.kind, ReviewNoticeKind.dropped);
  });

  test('scanner errors while adding become a notice; pages stay', () async {
    ctrl().attach(scanJob(scanPages(2)));
    await settle();
    scanner.replies.add(const DocScanException('camera_denied'));
    await ctrl().addFromCamera();
    expect(state().count, 2);
    expect(state().task, ReviewTask.none);
    expect(state().notice?.kind, ReviewNoticeKind.scanError);
    expect(state().notice?.error?.code, 'camera_denied');
  });

  test('gallery (iPhone): picked photos become pages, picker copies are removed, cropped ones toggle', () async {
    ctrl().attach(scanJob(scanPages(1)));
    await settle();
    gallery.picks = ['/tmp/picked/a.heic', '/tmp/picked/b.jpg'];
    final original = scanPage(9, width: 2500, height: 1875, dir: '/fake/scan_pages/g');
    scanner.replies.add(
      DocScanPages(
        pages: [
          scanPage(2, dir: '/fake/scan_pages/g', original: original),
          scanPage(3, dir: '/fake/scan_pages/g'),
        ],
        total: 2,
      ),
    );
    await ctrl().addFromGallery();
    expect(scanner.imported.single, ['/tmp/picked/a.heic', '/tmp/picked/b.jpg']);
    expect(scanner.calls.last.maxPages, 29);
    expect(gallery.discardedPicks.single, ['/tmp/picked/a.heic', '/tmp/picked/b.jpg']);
    expect(state().count, 3);
    final cropped = state().pages[1];
    expect(cropped.base.path, original.path, reason: 'the crop base is the uncropped photo');
    expect(state().pages[2].base.path, '/fake/scan_pages/g/page_03.jpg');

    // Hech narsa tanlanmadi — jim.
    gallery.picks = const [];
    await ctrl().addFromGallery();
    expect(scanner.imported, hasLength(1));
    expect(state().task, ReviewTask.none);
  });

  test('preview PDF: the title and current turns go in; unchanged pages reuse the file; failure is a notice', () async {
    final tmp = await Directory.systemTemp.createTemp('scan_preview_test');
    addTearDown(() => tmp.delete(recursive: true));
    final real = _DiskScanFiles(tmp);
    final disk = _DiskPdfBuilder();
    final c = ProviderContainer(
      overrides: [
        ...scannerOverrides(files: real, builder: disk),
        ...scanEditOverrides(),
      ],
    );
    addTearDown(c.dispose);
    c.listen(scanReviewProvider, (_, _) {});
    final ctl = c.read(scanReviewProvider.notifier);
    ctl.attach(scanJob(scanPages(2)));
    await settle();
    final p1 = await ctl.preparePdf(title: 'Skan 21.11.2026 17:30');
    expect(p1, '${tmp.path}/Skan 21.11.2026 17-30.pdf');
    expect(disk.builds.single.title, 'Skan 21.11.2026 17:30');
    expect(await ctl.preparePdf(title: 'Skan 21.11.2026 17:30'), p1);
    expect(disk.builds, hasLength(1), reason: 'nothing changed — the same file');
    ctl.rotate(c.read(scanReviewProvider).pages.first.key);
    await ctl.preparePdf(title: 'Skan 21.11.2026 17:30');
    expect(disk.builds, hasLength(2));
    expect(disk.builds.last.pages.first.turns, 1);
    await ctl.preparePdf(title: 'Boshqa nom');
    expect(disk.builds, hasLength(3));
    expect(File(p1!).existsSync(), isFalse, reason: 'the old preview file is removed');

    disk.fail = true;
    ctl.rotate(c.read(scanReviewProvider).pages.first.key);
    expect(await ctl.preparePdf(title: 'X'), isNull);
    expect(c.read(scanReviewProvider).notice?.kind, ReviewNoticeKind.buildFailed);
    expect(c.read(scanReviewProvider).task, ReviewTask.none);
  });

  test('save: the store gets the title, pages in order with their turns; the list is told', () async {
    ctrl().attach(scanJob(scanPages(3)));
    await settle();
    ctrl().move(2, 0);
    ctrl().rotate(state().pages.first.key);
    final rev = container.read(scansRevisionProvider);
    final saved = await ctrl().save(userId: 'u-scan', title: 'Ijara shartnomasi');
    expect(saved!.name, 'Ijara shartnomasi');
    expect(store.created.single, (name: 'Ijara shartnomasi', pages: 3));
    // Sahifalar «Avto» filtri bilan tayyorlangan: PDF'ga natija fayllari, tartib bilan.
    expect(builder.builds.single.pages.map((p) => p.path), [for (final p in state().pages) p.render!.page.path]);
    expect(builder.builds.single.pages.map((p) => p.path.split('/').last.split('_')[1]), ['3', '1', '2']);
    expect(builder.builds.single.pages.first.turns, 1);
    expect(container.read(scansRevisionProvider), rev + 1);

    store.failCreate = true;
    expect(await ctrl().save(userId: 'u-scan', title: 'X'), isNull);
    expect(state().notice?.kind, ReviewNoticeKind.saveFailed);
    expect(
      await ctrl().save(userId: '', title: 'X'),
      isNull,
      reason: 'no account — nothing is written',
    );
  });

  test('closing the review deletes every temporary page (removed and originals too) and the preview folder', () async {
    ctrl().attach(scanJob(scanPages(2)));
    await settle();
    final original = scanPage(8, dir: '/fake/scan_pages/g');
    scanner.replies.add(
      DocScanPages(
        pages: [scanPage(5, dir: '/fake/scan_pages/g', original: original)],
        total: 1,
      ),
    );
    gallery.picks = ['/tmp/p.jpg'];
    await ctrl().addFromGallery();
    ctrl().remove(state().pages.first.key);
    await ctrl().preparePdf(title: 'T');
    sub.close();
    container.dispose();
    await settle();
    final renders = [for (final spec in renderer.specs) spec.outPath];
    expect(renders, hasLength(3), reason: 'every page got its «Avto» version');
    expect(files.discarded.toSet(), {
      '/fake/scan_pages/a/page_01.jpg',
      '/fake/scan_pages/a/page_02.jpg',
      '/fake/scan_pages/g/page_05.jpg',
      '/fake/scan_pages/g/page_08.jpg',
      ...renders,
    });
    expect(files.dropped, 1);
  });

  test('pages that arrive after the review closed are deleted, not kept', () async {
    final gate = Completer<void>();
    ctrl().attach(scanJob(scanPages(2, dir: '/fake/scan_pages/late'), hold: gate.future));
    sub.close();
    container.dispose();
    gate.complete();
    await settle();
    await settle();
    expect(files.discarded, ['/fake/scan_pages/late/page_01.jpg', '/fake/scan_pages/late/page_02.jpg']);
  });

  group('CamScanner-like editing', () {
    test('new pages get «Avto» and are prepared in the background, one at a time', () async {
      final gate = Completer<void>();
      renderer.hold = gate;
      ctrl().attach(scanJob(scanPages(3)));
      await settle();
      expect(state().pages.map((p) => p.edit.filter), everyElement(ScanFilter.auto));
      expect(state().processing, 3);
      expect(renderer.specs, hasLength(1), reason: 'one page at a time (memory)');
      expect(state().pages.first.image.path, '/fake/scan_pages/a/page_01.jpg', reason: 'the scan shows until ready');
      gate.complete();
      renderer.hold = null;
      await settle();
      await settle();
      expect(renderer.specs.map((s) => s.source), paths());
      expect(renderer.specs.map((s) => s.filter), everyElement(ScanFilter.auto));
      expect(renderer.specs.map((s) => s.quad), everyElement(isNull));
      expect(renderer.specs.first.outPath, startsWith('/fake/work/0/'));
      expect(renderer.specs.first.maxSide, 2500);
      expect(state().processing, 0);
      expect(state().pages.first.image.path, renderer.specs.first.outPath);
      expect(state().pages.first.pdf.path, renderer.specs.first.outPath);
    });

    test('a changed filter is prepared first; «Asl» needs no work', () async {
      final gate = Completer<void>();
      renderer.hold = gate;
      ctrl().attach(scanJob(scanPages(3)));
      await settle();
      final third = state().pages[2].key;
      ctrl().setFilter(third, ScanFilter.bw);
      gate.complete();
      renderer.hold = null;
      for (var i = 0; i < 6; i++) {
        await settle();
      }
      expect(renderer.specs.map((s) => s.source.substring(s.source.length - 6)), ['01.jpg', '03.jpg', '02.jpg']);
      expect(renderer.specs[1].filter, ScanFilter.bw);
      final n = renderer.specs.length;
      ctrl().setFilter(third, ScanFilter.original);
      await settle();
      expect(renderer.specs, hasLength(n), reason: 'the original needs no processing');
      expect(state().pages[2].ready, isTrue);
      expect(state().pages[2].image.path, '/fake/scan_pages/a/page_03.jpg');
    });

    test('a result for an outdated edit is dropped and its file deleted', () async {
      final gate = Completer<void>();
      renderer.hold = gate;
      ctrl().attach(scanJob(scanPages(1)));
      await settle();
      final key = state().pages.single.key;
      ctrl().setFilter(key, ScanFilter.gray);
      gate.complete();
      renderer.hold = null;
      for (var i = 0; i < 4; i++) {
        await settle();
      }
      expect(renderer.specs.map((s) => s.filter), [ScanFilter.auto, ScanFilter.gray]);
      expect(files.discarded, [renderer.specs.first.outPath]);
      expect(state().pages.single.image.path, renderer.specs.last.outPath);
      // Yangi natija kelsa — eskisi o'chadi.
      ctrl().setFilter(key, ScanFilter.bright);
      await settle();
      await settle();
      expect(files.discarded, [renderer.specs[0].outPath, renderer.specs[1].outPath]);
    });

    test('a failed page keeps its scan and says so once', () async {
      renderer.failSources.add('/fake/scan_pages/a/page_01.jpg');
      ctrl().attach(scanJob(scanPages(2)));
      await settle();
      await settle();
      final first = state().pages.first;
      expect(first.ready, isTrue);
      expect(first.failed, first.edit);
      expect(first.image.path, '/fake/scan_pages/a/page_01.jpg');
      expect(state().notice?.kind, ReviewNoticeKind.renderFailed);
      expect(state().pages[1].render, isNotNull);
    });

    test('«Hammasiga»: every other page changes, the viewed one goes first', () async {
      ctrl().attach(scanJob(scanPages(3)));
      await settle();
      await settle();
      renderer.specs.clear();
      final last = state().pages[2].key;
      expect(ctrl().setFilterAll(ScanFilter.gray, first: last), 3);
      for (var i = 0; i < 6; i++) {
        await settle();
      }
      expect(renderer.specs.map((s) => s.source.substring(s.source.length - 6)), ['03.jpg', '01.jpg', '02.jpg']);
      expect(state().pages.map((p) => p.edit.filter), everyElement(ScanFilter.gray));
      expect(ctrl().setFilterAll(ScanFilter.gray), 0, reason: 'nothing to change');
    });

    test('crop: gallery pages crop their original (corners = «Avto»), full keeps it as is', () async {
      final original = DocScanPage(
        path: '/fake/scan_pages/g/page_01_original.jpg',
        width: 2500,
        height: 1875,
        bytes: 1,
        corners: const [0.1, 0.1, 0.9, 0.12, 0.92, 0.9, 0.08, 0.88],
      );
      ctrl().attach(
        scanJob(
          DocScanPages(
            pages: [
              DocScanPage(
                path: '/fake/scan_pages/g/page_01.jpg',
                width: 1700,
                height: 2400,
                bytes: 1,
                original: original,
                corners: const [0.1, 0.1, 0.9, 0.12, 0.92, 0.9, 0.08, 0.88],
              ),
              scanPage(2),
            ],
            total: 2,
          ),
        ),
      );
      await settle();
      await settle();
      final g = state().pages.first;
      expect(g.detected, isNotNull);
      expect(g.detected!.tl, const Offset(0.1, 0.1));
      expect(g.cropQuad, g.detected, reason: 'the crop screen starts from the found edges');
      renderer.specs.clear();

      const quad = ScanQuad(Offset(0.2, 0.1), Offset(0.8, 0.1), Offset(0.8, 0.9), Offset(0.2, 0.9));
      ctrl().setCrop(g.key, quad, turns: 1);
      await settle();
      await settle();
      expect(renderer.specs.single.source, original.path);
      expect(renderer.specs.single.quad, quad.toList());
      expect(state().pages.first.turns, 1);

      ctrl().setFilter(g.key, ScanFilter.original);
      ctrl().setCrop(g.key, ScanQuad.full);
      await settle();
      expect(state().pages.first.ready, isTrue);
      expect(state().pages.first.image.path, original.path, reason: 'the whole photo, untouched');

      // Kamera sahifasi — o'zi kesiladi.
      renderer.specs.clear();
      ctrl().setCrop(state().pages[1].key, quad);
      await settle();
      await settle();
      expect(renderer.specs.single.source, '/fake/scan_pages/a/page_02.jpg');
      expect(renderer.specs.single.quad, quad.toList());
    });

    test('saving and the PDF wait for pages that are still being prepared', () async {
      final gate = Completer<void>();
      renderer.hold = gate;
      ctrl().attach(scanJob(scanPages(2)));
      await settle();
      var done = false;
      final saving = ctrl().save(userId: 'u-scan', title: 'T').then((v) {
        done = true;
        return v;
      });
      await settle();
      expect(state().task, ReviewTask.saving);
      expect(done, isFalse);
      expect(builder.builds, isEmpty);
      gate.complete();
      renderer.hold = null;
      final saved = await saving;
      expect(saved, isNotNull);
      expect(builder.builds.single.pages.map((p) => p.path), [for (final s in renderer.specs) s.outPath]);
    });

    test('images (JPG): plain pages are copied, turned ones are rendered with the turn', () async {
      ctrl().attach(scanJob(scanPages(3)));
      await settle();
      await settle();
      ctrl().rotate(state().pages[1].key);
      renderer.specs.clear();
      final out = await ctrl().prepareImages(title: 'Ijara: 2026');
      expect(out, isNotNull);
      expect(out!.paths, [
        '/fake/share/0/Ijara- 2026 1.jpg',
        '/fake/share/0/Ijara- 2026 2.jpg',
        '/fake/share/0/Ijara- 2026 3.jpg',
      ]);
      expect(files.copies.map((c) => c.to), [out.paths[0], out.paths[2]]);
      expect(files.copies.first.from, state().pages.first.image.path);
      expect(renderer.specs.single.turns, 1);
      expect(renderer.specs.single.source, state().pages[1].image.path);
      expect(renderer.specs.single.filter, ScanFilter.original, reason: 'the page is already processed');
      expect(state().task, ReviewTask.none);

      files.ok = false;
      expect(await ctrl().prepareImages(title: 'X'), isNull);
      expect(state().notice?.kind, ReviewNoticeKind.exportFailed);
    });

    test('a single page is shared as "<name>.jpg"', () async {
      ctrl().attach(scanJob(scanPages(1)));
      await settle();
      await settle();
      final out = await ctrl().prepareImages(title: 'Pasport');
      expect(out!.paths, ['/fake/share/0/Pasport.jpg']);
    });
  });
}

/// Haqiqiy vaqtinchalik papka (kesh tekshiruvi uchun).
class _DiskScanFiles extends EditScanFiles {
  _DiskScanFiles(this.dir);

  final Directory dir;

  @override
  Future<Directory> newPreviewDir() async => dir;
}

/// Faylga yozadigan soxta yig'uvchi.
class _DiskPdfBuilder extends FakeScanPdfBuilder {
  @override
  Future<int> build({
    required List<ScanPdfPage> pages,
    required String outPath,
    required String title,
    ScanPdfOptions options = const ScanPdfOptions(),
  }) async {
    final size = await super.build(pages: pages, outPath: outPath, title: title, options: options);
    await File(outPath).writeAsString('%PDF-1.4');
    return size;
  }
}
