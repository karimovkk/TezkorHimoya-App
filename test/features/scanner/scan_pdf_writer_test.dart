import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tezkor_himoya_app/features/scanner/data/jpeg_info.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';

/// [w]×[h] rangli JPEG.
Uint8List _jpeg(int w, int h) {
  final image = img.Image(width: w, height: h);
  img.fill(image, color: img.ColorRgb8(250, 248, 240));
  img.fillRect(image, x1: 2, y1: 2, x2: w ~/ 2, y2: h ~/ 4, color: img.ColorRgb8(20, 40, 200));
  return img.encodeJpg(image, quality: 80);
}

/// Kulrang JPEG sarlavhasi (bitta komponentli SOF0) — `image` paketi faqat
/// rangli yozadi; sarlavha o'qish va PDF tuzilmasi uchun yetarli.
Uint8List _grayHeader(int w, int h) => Uint8List.fromList([
  0xFF, 0xD8, 0xFF, 0xC0, 0x00, 0x0B, 0x08, h >> 8, h & 0xFF, w >> 8, w & 0xFF, 0x01, 0x01, 0x11, 0x00, //
  0xFF, 0xD9,
]);

/// EXIF APP1 (faqat Orientation) qo'shilgan JPEG.
Uint8List _withOrientation(Uint8List jpeg, int orientation, {bool little = false}) {
  final tiff = little
      ? [
          0x49,
          0x49,
          0x2A,
          0x00,
          0x08,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          0x12,
          0x01,
          0x03,
          0x00,
          0x01,
          0x00,
          0x00,
          0x00,
          orientation,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
        ]
      : [
          0x4D,
          0x4D,
          0x00,
          0x2A,
          0x00,
          0x00,
          0x00,
          0x08,
          0x00,
          0x01,
          0x01,
          0x12,
          0x00,
          0x03,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          orientation,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
          0x00,
        ];
  final payload = [0x45, 0x78, 0x69, 0x66, 0x00, 0x00, ...tiff];
  final len = payload.length + 2;
  return Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE1, len >> 8, len & 0xFF, ...payload, ...jpeg.sublist(2)]);
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('scan_pdf_test'));
  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<String> page(String name, Uint8List bytes) async {
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes);
    return f.path;
  }

  group('JpegInfo', () {
    test('size and colour components come from the SOF header', () {
      final rgb = JpegInfo.parse(_jpeg(64, 90))!;
      expect((rgb.width, rgb.height, rgb.components, rgb.orientation), (64, 90, 3, 1));
      final gray = JpegInfo.parse(_grayHeader(30, 20))!;
      expect((gray.width, gray.height, gray.components), (30, 20, 1));
    });

    test('EXIF orientation (big and little endian) becomes clockwise quarter turns', () {
      final base = _jpeg(40, 20);
      for (final (o, turns) in [(1, 0), (3, 2), (6, 1), (8, 3)]) {
        expect(JpegInfo.parse(_withOrientation(base, o))!.exifTurns, turns, reason: 'MM $o');
        expect(JpegInfo.parse(_withOrientation(base, o, little: true))!.exifTurns, turns, reason: 'II $o');
      }
      expect(JpegInfo.parse(_withOrientation(base, 6))!.width, 40, reason: 'stored size, not the rotated one');
    });

    test('not a JPEG or a cut header — null', () {
      expect(JpegInfo.parse(Uint8List.fromList(utf8.encode('%PDF-1.4'))), isNull);
      expect(JpegInfo.parse(Uint8List(0)), isNull);
      final cut = _jpeg(10, 10).sublist(0, 20);
      expect(JpegInfo.parse(cut), isNull);
    });
  });

  group('ScanPdfWriter', () {
    test('A4 pages (landscape for a landscape picture), JPEG kept as is, valid xref and title', () async {
      final portrait = _jpeg(170, 240);
      final landscape = _jpeg(240, 170);
      final pages = [
        ScanPdfPage(path: await page('1.jpg', portrait)),
        ScanPdfPage(path: await page('2.jpg', landscape)),
        // Tik rasm 90° burilgan — yotiq varaq.
        ScanPdfPage(path: await page('3.jpg', portrait), turns: 1),
      ];
      final out = '${dir.path}/Skan 21.11.2026 17-30.pdf';
      final size = ScanPdfWriter.write(
        pages: pages,
        outPath: out,
        title: 'Ijara shartnomasi — Ўзбекча ʼ',
        created: DateTime(2026, 11, 21, 17, 30),
      );
      final bytes = await File(out).readAsBytes();
      expect(size, bytes.length);
      expect(File('$out.part').existsSync(), isFalse);
      final text = latin1.decode(bytes);
      expect(text.startsWith('%PDF-1.4\n'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      expect(text, contains('/Type /Pages /Count 3'));
      expect(RegExp(r'/MediaBox \[0 0 595\.28 841\.89\]').allMatches(text), hasLength(1));
      expect(RegExp(r'/MediaBox \[0 0 841\.89 595\.28\]').allMatches(text), hasLength(2));
      // JPEG o'zgarmasdan joylangan (qayta siqilmagan).
      expect(_indexOf(bytes, portrait), greaterThan(0));
      expect(_indexOf(bytes, landscape), greaterThan(0));
      expect(RegExp(r'/Filter /DCTDecode').allMatches(text), hasLength(3));
      // Nom UTF-16 (kirill va tutuq belgisi ham).
      final hex = 'Ijara shartnomasi — Ўзбекча ʼ'.codeUnits
          .map((u) => u.toRadixString(16).toUpperCase().padLeft(4, '0'))
          .join();
      expect(text, contains('/Title <FEFF$hex>'));
      expect(text, contains("/CreationDate (D:20261121173000"));

      // xref: har yozuv "N 0 obj" boshiga ko'rsatadi; startxref — "xref" boshiga.
      final start = int.parse(RegExp(r'startxref\n(\d+)\n').firstMatch(text)!.group(1)!);
      expect(text.substring(start, start + 4), 'xref');
      final entries = RegExp(r'(\d{10}) 00000 n \n').allMatches(text.substring(start)).toList();
      expect(entries, hasLength(3 + 3 * 3));
      for (var i = 0; i < entries.length; i++) {
        final offset = int.parse(entries[i].group(1)!);
        expect(text.substring(offset).startsWith('${i + 1} 0 obj\n'), isTrue, reason: 'object ${i + 1}');
      }
      expect(RegExp(r'0000000000 65535 f \n').hasMatch(text), isTrue);
      expect(text, contains('/Size 13 /Root 1 0 R /Info 3 0 R'));

      // Har oqim uzunligi aynan /Length.
      for (final m in RegExp(r'/Length (\d+) >>\nstream\n').allMatches(text)) {
        final length = int.parse(m.group(1)!);
        expect(text.substring(m.end + length).startsWith('\nendstream'), isTrue);
      }
    });

    test('placement matrices: the picture fills the page and keeps its aspect at every turn', () {
      // 0°: [bw 0 0 bh ox oy]; 90°: tepasi o'ngga; 180°: teskari; 270°: tepasi chapga.
      expect(ScanPdfWriter.placement(0, 100, 200, 10, 20), [100, 0, 0, 200, 10, 20]);
      expect(ScanPdfWriter.placement(1, 100, 200, 10, 20), [0, -200, 100, 0, 10, 220]);
      expect(ScanPdfWriter.placement(2, 100, 200, 10, 20), [-100, 0, 0, -200, 110, 220]);
      expect(ScanPdfWriter.placement(3, 100, 200, 10, 20), [0, 200, -100, 0, 110, 20]);
      // Rasmning chap yuqori burchagi (0,1) har burilishda qutining o'sha burchagiga tushadi.
      (double, double) map(List<double> m, double u, double v) =>
          (m[0] * u + m[2] * v + m[4], m[1] * u + m[3] * v + m[5]);
      expect(map(ScanPdfWriter.placement(0, 100, 200, 10, 20), 0, 1), (10, 220), reason: 'top-left stays top-left');
      expect(map(ScanPdfWriter.placement(1, 100, 200, 10, 20), 0, 1), (110, 220), reason: '90°: top-left → top-right');
      expect(map(ScanPdfWriter.placement(2, 100, 200, 10, 20), 0, 1), (110, 20), reason: '180°: → bottom-right');
      expect(map(ScanPdfWriter.placement(3, 100, 200, 10, 20), 0, 1), (10, 20), reason: '270°: → bottom-left');
    });

    test('EXIF orientation is added to the user turn (the page matches what the screen shows)', () async {
      final rotated = _withOrientation(_jpeg(240, 170), 6); // ekranda tik ko'rinadi
      final out = '${dir.path}/exif.pdf';
      ScanPdfWriter.write(
        pages: [ScanPdfPage(path: await page('e.jpg', rotated))],
        outPath: out,
        created: DateTime(2026, 11, 21),
      );
      final text = latin1.decode(await File(out).readAsBytes());
      expect(text, contains('/MediaBox [0 0 595.28 841.89]'), reason: 'shown upright → portrait A4');
    });

    test('a missing or broken page fails with its index and leaves no file behind', () async {
      final good = await page('ok.jpg', _jpeg(20, 30));
      final out = '${dir.path}/bad.pdf';
      expect(
        () => ScanPdfWriter.write(
          pages: [
            ScanPdfPage(path: good),
            ScanPdfPage(path: '${dir.path}/missing.jpg'),
          ],
          outPath: out,
          created: DateTime(2026),
        ),
        throwsA(isA<ScanPdfException>().having((e) => e.page, 'page', 1)),
      );
      final notJpeg = await page('x.jpg', Uint8List.fromList(utf8.encode('hello')));
      expect(
        () => ScanPdfWriter.write(
          pages: [ScanPdfPage(path: notJpeg)],
          outPath: out,
          created: DateTime(2026),
        ),
        throwsA(isA<ScanPdfException>().having((e) => e.page, 'page', 0)),
      );
      expect(File(out).existsSync(), isFalse);
      expect(File('$out.part').existsSync(), isFalse);
      expect(() => ScanPdfWriter.write(pages: const [], outPath: out, created: DateTime(2026)), throwsArgumentError);
    });

    test('the background writer gives the same file; the size estimate is close', () async {
      final jpegs = [_jpeg(300, 420), _jpeg(420, 300), _grayHeader(200, 600)];
      final pages = [for (var i = 0; i < jpegs.length; i++) ScanPdfPage(path: await page('$i.jpg', jpegs[i]))];
      final out = '${dir.path}/bg.pdf';
      final size = await ScanPdfWriter.writeInBackground(pages: pages, outPath: out, title: 'Scan');
      expect(size, await File(out).length());
      final estimate = ScanPdfWriter.estimateBytes(jpegs.map((j) => j.length));
      expect((estimate - size).abs(), lessThan(800), reason: 'estimate $estimate vs $size');
      expect(latin1.decode(await File(out).readAsBytes()), contains('/ColorSpace /DeviceGray'));
    });
  });
}

int _indexOf(List<int> hay, List<int> needle) {
  outer:
  for (var i = 0; i <= hay.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}
