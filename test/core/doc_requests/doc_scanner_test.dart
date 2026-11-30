import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tezkor/doc_scanner.test');
  final calls = <MethodCall>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void handle(Future<Object?>? Function(MethodCall call) h) {
    messenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return h(call);
    });
  }

  /// Native qismdan Dart'ga chaqiruv (`captured`).
  Future<void> fromNative(String method, Object? args) => messenger.handlePlatformMessage(
    channel.name,
    const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
    (_) {},
  );

  setUp(calls.clear);
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    DocScanner.debugAvailable = null;
  });

  test('widget tests: unavailable and the channel is never called', () async {
    handle((_) async => true);
    final s = DocScanner(channel: channel, testEnvironment: true);
    expect(await s.isAvailable(), isFalse);
    await expectLater(s.scan(), throwsA(isA<DocScanException>()));
    await expectLater(s.scanPages(), throwsA(isA<DocScanException>()));
    expect(await s.openSettings(), isFalse);
    expect(calls, isEmpty);
  });

  test('isAvailable is asked once and cached; a missing plugin is "unavailable"', () async {
    handle((call) async => call.method == 'isAvailable' ? true : null);
    final s = DocScanner(channel: channel, testEnvironment: false);
    expect(await s.isAvailable(), isTrue);
    expect(await s.isAvailable(), isTrue);
    expect(calls.where((c) => c.method == 'isAvailable'), hasLength(1));
    final none = DocScanner(channel: const MethodChannel('tezkor/nothing_here'), testEnvironment: false);
    expect(await none.isAvailable(), isFalse);
  });

  test('scan (feature 2, one PDF): arguments, result, cancel and error codes — unchanged', () async {
    handle((call) async {
      if (call.method != 'scan') return null;
      return {'path': '/tmp/doc_scans/x/scan.pdf', 'pages': 3};
    });
    final s = DocScanner(channel: channel, testEnvironment: false);
    final r = await s.scan(maxPages: 20, quality: 0.7);
    expect(r!.path, '/tmp/doc_scans/x/scan.pdf');
    expect(r.pages, 3);
    expect(calls.single.arguments, {'maxPages': 20, 'quality': 0.7});

    handle((_) async => null);
    expect(await s.scan(), isNull, reason: 'cancelled');

    for (final code in ['busy', 'no_window', 'scan', 'write', 'camera_denied', 'camera_restricted', 'unavailable']) {
      handle((_) async => throw PlatformException(code: code));
      await expectLater(s.scan(), throwsA(isA<DocScanException>().having((e) => e.code, 'code', code)));
    }
    expect(await s.isAvailable(), isFalse, reason: '"unavailable" is remembered');

    handle((_) async => {'pages': 1});
    await expectLater(s.scan(), throwsA(isA<DocScanException>().having((e) => e.code, 'code', 'write')));
  });

  test('scanPages: arguments, every page with its size, the total and the dropped count', () async {
    handle((call) async {
      expect(call.method, 'scanPages');
      return {
        'pages': [
          {'path': '/tmp/scan_pages/u/page_01.jpg', 'width': 1700, 'height': 2400, 'bytes': 412000},
          {'path': '/tmp/scan_pages/u/page_02.jpg', 'width': 2400, 'height': 1700, 'bytes': 398000},
          {'width': 1, 'height': 1},
        ],
        'total': 33,
      };
    });
    final s = DocScanner(channel: channel, testEnvironment: false);
    final r = await s.scanPages(maxPages: 30, quality: 0.8, maxSide: 2500);
    expect(calls.single.arguments, {'maxPages': 30, 'quality': 0.8, 'maxSide': 2500});
    expect(r!.pages.map((p) => p.path), ['/tmp/scan_pages/u/page_01.jpg', '/tmp/scan_pages/u/page_02.jpg']);
    expect(r.pages.first.width, 1700);
    expect(r.pages.first.height, 2400);
    expect(r.pages.first.bytes, 412000);
    expect(r.pages.first.original, isNull);
    expect(r.total, 33);
    expect(r.dropped, 31, reason: 'a page without a path is skipped too');
  });

  test('scanPages: cancel and an empty result are null; a broken reply is a "write" error', () async {
    final s = DocScanner(channel: channel, testEnvironment: false);
    handle((_) async => null);
    expect(await s.scanPages(), isNull);
    handle((_) async => {'pages': <Object?>[], 'total': 0});
    expect(await s.scanPages(), isNull);
    handle((_) async => {'total': 2});
    await expectLater(s.scanPages(), throwsA(isA<DocScanException>().having((e) => e.code, 'code', 'write')));
    for (final code in ['busy', 'camera_denied', 'network', 'write']) {
      handle((_) async => throw PlatformException(code: code));
      await expectLater(s.scanPages(), throwsA(isA<DocScanException>().having((e) => e.code, 'code', code)));
    }
    expect(const DocScanException('camera_denied').camera, isTrue);
    expect(const DocScanException('camera_restricted').camera, isTrue);
    expect(const DocScanException('scan').camera, isFalse);
  });

  test('"captured" from the native side reaches only the scan that is waiting', () async {
    final s = DocScanner(channel: channel, testEnvironment: false);
    final seen = <(int, int)>[];
    handle((call) async {
      // Kamera yopildi: varaqlar yozilmoqda — avval "captured", keyin javob.
      await fromNative('captured', {'pages': 3, 'total': 5});
      return {
        'pages': [
          for (var i = 1; i <= 3; i++)
            {'path': '/tmp/scan_pages/u/page_0$i.jpg', 'width': 10, 'height': 14, 'bytes': 9},
        ],
        'total': 5,
      };
    });
    final r = await s.scanPages(onCaptured: (pages, total) => seen.add((pages, total)));
    expect(seen, [(3, 5)]);
    expect(r!.pages, hasLength(3));
    // Kutayotgan skan yo'q — chaqiruv jim tashlanadi.
    await fromNative('captured', {'pages': 2});
    expect(seen, hasLength(1));
  });

  test('importImages: iPhone only; cropped photos carry their uncropped original', () async {
    handle((call) async {
      expect(call.method, 'importImages');
      return {
        'pages': [
          {
            'path': '/tmp/scan_pages/g/page_01.jpg',
            'width': 1600,
            'height': 2200,
            'bytes': 300,
            'original': {'path': '/tmp/scan_pages/g/page_01_original.jpg', 'width': 2500, 'height': 1875, 'bytes': 500},
          },
          {'path': '/tmp/scan_pages/g/page_02.jpg', 'width': 1875, 'height': 2500, 'bytes': 280},
        ],
        'total': 2,
      };
    });
    final ios = DocScanner(channel: channel, testEnvironment: false, ios: true);
    expect(ios.galleryImport, isTrue);
    final r = await ios.importImages(['/tmp/a.heic', '/tmp/b.jpg'], maxPages: 12);
    expect(calls.single.arguments, {
      'paths': ['/tmp/a.heic', '/tmp/b.jpg'],
      'maxPages': 12,
      'quality': 0.8,
      'maxSide': 2500,
    });
    expect(r.pages.first.original!.path, '/tmp/scan_pages/g/page_01_original.jpg');
    expect(r.pages.first.original!.width, 2500);
    expect(r.pages.last.original, isNull);

    handle((_) async => {'pages': <Object?>[]});
    await expectLater(ios.importImages(['/tmp/a.jpg']), throwsA(isA<DocScanException>()));
    handle((_) async => throw PlatformException(code: 'import'));
    await expectLater(
      ios.importImages(['/tmp/a.jpg']),
      throwsA(isA<DocScanException>().having((e) => e.code, 'code', 'import')),
    );

    calls.clear();
    final android = DocScanner(channel: channel, testEnvironment: false, ios: false);
    expect(android.galleryImport, isFalse, reason: 'ML Kit has its own gallery button');
    await expectLater(
      android.importImages(['/tmp/a.jpg']),
      throwsA(isA<DocScanException>().having((e) => e.code, 'code', 'unavailable')),
    );
    expect(calls, isEmpty);
  });

  test('importImages: the found edges come with the cropped page (0…1); broken corners are ignored', () async {
    handle((call) async {
      return {
        'pages': [
          {
            'path': '/tmp/scan_pages/g/page_01.jpg',
            'width': 1600,
            'height': 2200,
            'bytes': 300,
            'original': {'path': '/tmp/scan_pages/g/page_01_original.jpg', 'width': 2500, 'height': 1875, 'bytes': 500},
            'corners': [0.1, 0.12, 0.9, 0.08, 0.95, 0.9, 0.05, 1.2],
          },
          {
            'path': '/tmp/scan_pages/g/page_02.jpg',
            'width': 1600,
            'height': 2200,
            'bytes': 300,
            'corners': [0.1, 0.12, 0.9],
          },
          {
            'path': '/tmp/scan_pages/g/page_03.jpg',
            'width': 1600,
            'height': 2200,
            'bytes': 300,
            'corners': [0.1, 0.12, 0.9, 0.08, 0.95, 0.9, 0.05, 'x'],
          },
        ],
        'total': 3,
      };
    });
    final ios = DocScanner(channel: channel, testEnvironment: false, ios: true);
    final r = await ios.importImages(['/tmp/a.jpg', '/tmp/b.jpg', '/tmp/c.jpg']);
    expect(r.pages[0].corners, [0.1, 0.12, 0.9, 0.08, 0.95, 0.9, 0.05, 1.0], reason: 'clamped into the photo');
    expect(r.pages[0].original!.corners, isNull);
    expect(r.pages[1].corners, isNull);
    expect(r.pages[2].corners, isNull);
  });

  test('openSettings asks the native side; errors are a quiet false', () async {
    final s = DocScanner(channel: channel, testEnvironment: false);
    handle((call) async => call.method == 'openSettings');
    expect(await s.openSettings(), isTrue);
    handle((_) async => throw PlatformException(code: 'x'));
    expect(await s.openSettings(), isFalse);
  });

  test('debugAvailable override', () async {
    DocScanner.debugAvailable = true;
    expect(await DocScanner(channel: channel, testEnvironment: true).isAvailable(), isTrue);
  });
}
