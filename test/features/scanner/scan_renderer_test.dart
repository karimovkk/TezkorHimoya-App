import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tezkor_himoya_app/features/scanner/data/jpeg_info.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_renderer.dart';

// To'liq o'lchamdagi tayyorlash haqiqiy fayllar bilan: JPEG/PNG o'qiladi,
// kesiladi, filtr va burilish qo'llanadi, natija — PDF'ga yaroqli JPEG.

/// Stol ustida qiya turgan hujjat surati (JPEG), qog'oz to'rtburchagi — [quad] (0…1).
File _photo(Directory dir, List<double> quad, {int w = 600, int h = 800, String name = 'photo.jpg'}) {
  final image = img.Image(width: w, height: h);
  final q = [for (var i = 0; i < 8; i++) quad[i] * (i.isEven ? w : h)];
  bool inside(double x, double y) {
    bool left(double ax, double ay, double bx, double by) => (bx - ax) * (y - ay) - (by - ay) * (x - ax) >= 0;
    return left(q[0], q[1], q[2], q[3]) &&
        left(q[2], q[3], q[4], q[5]) &&
        left(q[4], q[5], q[6], q[7]) &&
        left(q[6], q[7], q[0], q[1]);
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final paper = inside(x + 0.5, y + 0.5);
      final text = paper && (y ~/ 12).isEven && y % 12 < 4 && x % 50 < 40;
      image.setPixelRgb(
        x,
        y,
        text ? 40 : (paper ? 236 : 50),
        text ? 40 : (paper ? 226 : 38),
        text ? 46 : (paper ? 190 : 30),
      );
    }
  }
  final f = File('${dir.path}/$name');
  f.writeAsBytesSync(name.endsWith('.png') ? img.encodePng(image) : img.encodeJpg(image, quality: 90));
  return f;
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('scan_render_test'));
  tearDown(() => dir.delete(recursive: true));

  const quad = [0.12, 0.1, 0.86, 0.14, 0.9, 0.9, 0.08, 0.86];

  test('crop + «Avto»: a straight page as a JPEG the PDF writer accepts; no ".part" left', () {
    final src = _photo(dir, quad);
    final out = '${dir.path}/out.jpg';
    final page = ScanRenderer.renderSync(
      ScanRenderSpec(source: src.path, outPath: out, quad: quad, filter: ScanFilter.auto),
    );
    final expected = ScanImageOps.warpSize([for (var i = 0; i < 8; i++) quad[i] * (i.isEven ? 600 : 800)]);
    expect((page.width, page.height), (expected.width, expected.height));
    expect(File('$out.part').existsSync(), isFalse);
    final bytes = File(out).readAsBytesSync();
    expect(page.bytes, bytes.length);
    final info = JpegInfo.parse(bytes)!;
    expect((info.width, info.height), (page.width, page.height));
    expect(info.exifTurns, 0);
    // Burchaklar qog'oz ichida: to'q stol qolmadi, qog'oz oqardi.
    final decoded = img.decodeJpg(bytes)!;
    for (final (x, y) in [(3, 3), (page.width - 4, 3), (3, page.height - 4), (page.width - 4, page.height - 4)]) {
      final p = decoded.getPixel(x, y);
      expect(p.r, greaterThan(200), reason: 'corner ($x,$y) is paper');
    }

    final pdf = '${dir.path}/doc.pdf';
    final size = ScanPdfWriter.write(
      pages: [
        ScanPdfPage(path: out),
        ScanPdfPage(path: out, turns: 1),
      ],
      outPath: pdf,
      title: 'Skan',
      created: DateTime(2026, 11, 24),
    );
    final text = String.fromCharCodes(File(pdf).readAsBytesSync());
    expect(size, greaterThan(page.bytes));
    expect(text, startsWith('%PDF-1.4'));
    expect(text, contains('/Count 2'));
    expect(text, contains('/DCTDecode'));
    expect(text.trimRight(), endsWith('%%EOF'));
  });

  test('«Oq-qora» gives black and white pixels; a turn is baked in for JPG sharing', () {
    final src = _photo(dir, quad);
    final page = ScanRenderer.renderSync(
      ScanRenderSpec(source: src.path, outPath: '${dir.path}/bw.jpg', quad: quad, filter: ScanFilter.bw, turns: 1),
    );
    final decoded = img.decodeJpg(File(page.path).readAsBytesSync())!;
    expect(decoded.width, page.width);
    expect(page.width, greaterThan(page.height), reason: 'a portrait page turned a quarter is landscape');
    var extremes = 0, n = 0;
    for (var y = 0; y < decoded.height; y += 3) {
      for (var x = 0; x < decoded.width; x += 3) {
        final v = decoded.getPixel(x, y).r;
        if (v < 40 || v > 215) extremes++;
        n++;
      }
    }
    expect(extremes / n, greaterThan(0.85));
  });

  test('PNG sources and the long side limit; no crop needed', () {
    final src = _photo(dir, const [0, 0, 1, 0, 1, 1, 0, 1], w: 900, h: 300, name: 'wide.png');
    final page = ScanRenderer.renderSync(
      ScanRenderSpec(source: src.path, outPath: '${dir.path}/small.jpg', maxSide: 600, filter: ScanFilter.gray),
    );
    expect(math.max(page.width, page.height), 600);
    expect(page.height, 200);
  });

  test('a missing or broken source is a "decode" error', () async {
    expect(
      () => ScanRenderer.renderSync(ScanRenderSpec(source: '${dir.path}/none.jpg', outPath: '${dir.path}/x.jpg')),
      throwsA(isA<ScanRenderException>().having((e) => e.code, 'code', 'decode')),
    );
    final junk = File('${dir.path}/junk.jpg')..writeAsStringSync('not an image');
    expect(
      () => ScanRenderer.renderSync(ScanRenderSpec(source: junk.path, outPath: '${dir.path}/y.jpg')),
      throwsA(isA<ScanRenderException>()),
    );
    // Isolate'li yo'l ham (ilovadagidek).
    final src = _photo(dir, quad);
    final page = await ScanRenderer(inline: false)
        .render(ScanRenderSpec(source: src.path, outPath: '${dir.path}/iso.jpg', filter: ScanFilter.bright));
    expect(File(page.path).existsSync(), isTrue);
  });
}
