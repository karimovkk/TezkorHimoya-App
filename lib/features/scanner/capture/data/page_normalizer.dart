import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart' show DocScanPage;

/// Galereyadan olingan suratni skan varag'iga keltiradi (Android: iPhone'da
/// buni native `importImages` qiladi): EXIF burilishi piksellarga qo'llanadi,
/// uzun tomoni ≤ [maxSide] gacha kichraytiriladi, tik JPEG bo'lib [outPath]
/// ga yoziladi. Fon isolate'da ([normalizeInBackground]). Xato —
/// [PageNormalizeException] (`decode`, `write`).
abstract final class PageNormalizer {
  static Future<DocScanPage> normalizeInBackground(
    String path, {
    required String outPath,
    int maxSide = 2500,
    int quality = 85,
  }) => Isolate.run(() => normalizeSync(path, outPath: outPath, maxSide: maxSide, quality: quality));

  static DocScanPage normalizeSync(String path, {required String outPath, int maxSide = 2500, int quality = 85}) {
    img.Image? src;
    try {
      src = img.decodeImage(File(path).readAsBytesSync());
    } catch (_) {
      src = null;
    }
    if (src == null || src.width < 1 || src.height < 1) throw const PageNormalizeException('decode');
    if (src.exif.imageIfd.hasOrientation && src.exif.imageIfd.orientation != 1) src = img.bakeOrientation(src);
    final (w, h) = fitInside(src.width, src.height, maxSide);
    if (w != src.width || h != src.height) {
      src = img.copyResize(src, width: w, height: h, interpolation: img.Interpolation.average);
    }
    final bytes = img.encodeJpg(src, quality: quality.clamp(1, 100), chroma: img.JpegChroma.yuv420);
    final part = File('$outPath.part');
    try {
      part.writeAsBytesSync(bytes, flush: true);
      part.renameSync(outPath);
    } on FileSystemException {
      try {
        part.deleteSync();
      } catch (_) {}
      throw const PageNormalizeException('write');
    }
    return DocScanPage(path: outPath, width: src.width, height: src.height, bytes: bytes.length);
  }

  /// Nisbat saqlanib uzun tomoni ≤ [maxSide] bo'ladigan o'lcham (kichik rasm — o'zi).
  static (int, int) fitInside(int width, int height, int maxSide) {
    final long = math.max(width, height);
    if (long <= maxSide || maxSide <= 0) return (width, height);
    final k = maxSide / long;
    return (math.max(1, (width * k).round()), math.max(1, (height * k).round()));
  }
}

class PageNormalizeException implements Exception {
  const PageNormalizeException(this.code);

  final String code;

  @override
  String toString() => 'PageNormalizeException($code)';
}
