import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';

// PDF varaqlari (kanal `tezkor/pdf_pages` soxta): fayl, o'lchamlar, kesh,
// takroriy so'rov, chegaralar, yopish va xatolar.

const _channel = MethodChannel(PdfPageImages.channelName);

TypeMatcher<DocFileException> _problem(DocFileProblem p) =>
    isA<DocFileException>().having((e) => e.problem, 'problem', p);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temp;
  late List<MethodCall> calls;
  late Map<String, Object?> openReply;
  Object? openError;
  Object? renderError;
  Completer<void>? renderGate;
  String? openedPath;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('pdf_pages_test');
    PdfPageImages.tempDirectory = () async => temp;
    calls = [];
    openError = null;
    renderError = null;
    renderGate = null;
    openedPath = null;
    openReply = {
      'handle': 7,
      'pageCount': 6,
      'sizes': [595.0, 842.0, 842.0, 595.0, 1684.0, 595.0],
    };
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      final args = (call.arguments as Map).cast<String, Object?>();
      switch (call.method) {
        case 'open':
          openedPath = args['path']! as String;
          if (openError != null) throw openError!;
          return openReply;
        case 'render':
          await renderGate?.future;
          if (renderError != null) throw renderError!;
          final width = args['width']! as int;
          return img.encodePng(img.Image(width: width, height: (width * 1.414).round()));
        case 'close':
          return null;
      }
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  int renders() => calls.where((c) => c.method == 'render').length;
  final pdf = Uint8List.fromList('%PDF-1.7\n%test'.codeUnits);

  test('open: the bytes go to a private temp file; page count and sizes (missing → previous)', () async {
    final pages = await PdfPageImages.open(pdf);
    expect(openedPath, startsWith('${temp.path}/doc_viewer/'));
    expect(File(openedPath!).readAsBytesSync(), pdf);
    expect(pages.pageCount, 6);
    expect(pages.pageSizePt(0).width, 595);
    expect(pages.pageSizePt(1).width, 842, reason: 'landscape page');
    expect(pages.pageSizePt(2).width, 1684, reason: 'wide page');
    expect(pages.pageSizePt(5).width, 1684, reason: 'no size reported → previous page');
    pages.dispose();
  });

  test('render: decoded at the asked width; cached copies are clones (caller may dispose)', () async {
    final pages = await PdfPageImages.open(pdf);
    final a = await pages.render(0, 1000);
    expect(a.width, 1000);
    expect(renders(), 1);
    a.dispose();
    final b = await pages.render(0, 950);
    expect(b.width, 1000, reason: 'served from the cache');
    expect(renders(), 1);
    b.dispose();
    final c = await pages.render(0, 2000);
    expect(c.width, 2000, reason: 'a sharper image for zoom');
    expect(renders(), 2);
    c.dispose();
    pages.dispose();
  });

  test('the same page asked twice at once is drawn once', () async {
    final pages = await PdfPageImages.open(pdf);
    renderGate = Completer<void>();
    final first = pages.render(2, 800);
    final second = pages.render(2, 780);
    renderGate!.complete();
    final images = await Future.wait([first, second]);
    expect(renders(), 1);
    expect(images.map((i) => i.width), [800, 800]);
    for (final i in images) {
      i.dispose();
    }
    pages.dispose();
  });

  test('only a few pages stay in memory (oldest dropped)', () async {
    final pages = await PdfPageImages.open(pdf);
    for (var i = 0; i < PdfPageImages.cacheSize + 1; i++) {
      (await pages.render(i, 400)).dispose();
    }
    expect(renders(), PdfPageImages.cacheSize + 1);
    (await pages.render(PdfPageImages.cacheSize, 400)).dispose();
    expect(renders(), PdfPageImages.cacheSize + 1, reason: 'newest is cached');
    (await pages.render(0, 400)).dispose();
    expect(renders(), PdfPageImages.cacheSize + 2, reason: 'oldest was dropped');
    pages.dispose();
  });

  test('a phone with ≤ 4 GB: 2 pages in memory and ≤ 4 MP a page; more or unknown memory — 3 and 8 MP', () async {
    // "4 GB" telefon tizimda ~3,7 GiB ko'rsatadi.
    openReply['memory'] = 3800 * 1024 * 1024;
    final small = await PdfPageImages.open(pdf);
    expect((small.cacheLimit, small.pixelLimit), (2, 4000000));
    final w = small.widthFor(0, 9000);
    expect(w * w * 842 / 595, lessThanOrEqualTo(4000000 * 1.001));
    for (var i = 0; i < 3; i++) {
      (await small.render(i, 400)).dispose();
    }
    expect(renders(), 3);
    (await small.render(2, 400)).dispose();
    (await small.render(1, 400)).dispose();
    expect(renders(), 3, reason: 'the two newest are kept');
    (await small.render(0, 400)).dispose();
    expect(renders(), 4, reason: 'only two pages in memory: the oldest was dropped');
    small.dispose();

    openReply['memory'] = 6 * 1024 * 1024 * 1024;
    final big = await PdfPageImages.open(pdf);
    expect((big.cacheLimit, big.pixelLimit), (PdfPageImages.cacheSize, PdfPageImages.maxPixels));
    big.dispose();
    openReply.remove('memory');
    final unknown = await PdfPageImages.open(pdf);
    expect((unknown.cacheLimit, unknown.pixelLimit), (PdfPageImages.cacheSize, PdfPageImages.maxPixels));
    unknown.dispose();
  });

  test('width limits: at least 64 px, at most 4096 px and 8 MP', () async {
    final pages = await PdfPageImages.open(pdf);
    expect(pages.widthFor(0, 10), 64);
    expect(pages.widthFor(0, double.infinity), 1000);
    expect(pages.widthFor(2, 9000), 4096, reason: 'very wide page: width limit');
    for (final (page, aspect) in [(0, 842 / 595), (1, 595 / 842)]) {
      final w = pages.widthFor(page, 9000);
      expect(w * w * aspect, lessThanOrEqualTo(PdfPageImages.maxPixels * 1.001), reason: 'page $page: pixel limit');
      expect(w * w * aspect, greaterThan(PdfPageImages.maxPixels * 0.99));
    }
    pages.dispose();
  });

  test('dispose closes the native document and deletes the temp file; no renders after', () async {
    final pages = await PdfPageImages.open(pdf);
    (await pages.render(0, 300)).dispose();
    pages.dispose();
    pages.dispose();
    await pumpEventQueue();
    final close = calls.where((c) => c.method == 'close').toList();
    expect(close, hasLength(1));
    expect((close.single.arguments as Map)['handle'], 7);
    expect(File(openedPath!).existsSync(), isFalse);
    expect(() => pages.render(0, 300), throwsStateError);
  });

  test('a render finishing after dispose is dropped', () async {
    final pages = await PdfPageImages.open(pdf);
    renderGate = Completer<void>();
    final pending = pages.render(1, 300);
    pages.dispose();
    renderGate!.complete();
    await expectLater(pending, throwsStateError);
  });

  test('render errors reach the page (it shows "retry"); the next try asks again', () async {
    final pages = await PdfPageImages.open(pdf);
    renderError = PlatformException(code: 'render');
    await expectLater(pages.render(0, 300), throwsA(isA<PlatformException>()));
    renderError = null;
    (await pages.render(0, 300)).dispose();
    expect(renders(), 2);
    pages.dispose();
  });

  group('open errors', () {
    test('password-protected → encrypted; temp file removed', () async {
      openError = PlatformException(code: 'encrypted');
      await expectLater(PdfPageImages.open(pdf), throwsA(_problem(DocFileProblem.encrypted)));
      expect(File(openedPath!).existsSync(), isFalse);
    });

    test('not a PDF → damaged', () async {
      openError = PlatformException(code: 'invalid');
      await expectLater(PdfPageImages.open(pdf), throwsA(_problem(DocFileProblem.damaged)));
    });

    test('no pages → damaged, and the document is closed', () async {
      openReply = {'handle': 3, 'pageCount': 0, 'sizes': <double>[]};
      await expectLater(PdfPageImages.open(pdf), throwsA(_problem(DocFileProblem.damaged)));
      await pumpEventQueue();
      expect(calls.where((c) => c.method == 'close'), hasLength(1));
    });

    test('no native renderer on this platform → unsupported', () async {
      messenger.setMockMethodCallHandler(_channel, null);
      await expectLater(PdfPageImages.open(pdf), throwsA(_problem(DocFileProblem.unsupported)));
    });
  });
}
