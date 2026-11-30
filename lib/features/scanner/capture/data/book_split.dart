import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart' show DocScanPage;

/// Kitob rejimi (CamScanner'dagi "Kitob", 2026-11-24): ochiq ikki bet
/// (yoyilma) bitta suratda — bo'lish chizig'i bo'yicha ikki sahifaga
/// bo'linadi. Chiziq — rasm enining ulushi ([fraction], 0 — chap chet,
/// 1 — o'ng chet); standart — o'rtada.
///
/// - Chiziq [minFraction]…[maxFraction] oralig'ida: bitta bet juda tor
///   bo'lib qolmaydi.
/// - Sahifalar rasm o'zgarmasdan kesiladi (cho'zilmaydi): chap bet
///   `[0, x)`, o'ng bet `[x, w)`; bukilgan joydagi soya ikkala betda ham
///   bir xil qoladi.
/// - Asl yoyilma burilgan bo'lsa ([turns]) — avval buriladi, keyin bo'linadi.
/// - Og'ir ish fon isolate'da ([splitInBackground]); xotirada bir vaqtda
///   bitta yoyilma.
abstract final class BookSplit {
  static const minFraction = 0.2;
  static const maxFraction = 0.8;

  /// Standart chiziq — o'rtada.
  static const center = 0.5;

  /// Chiziqni ruxsat etilgan oraliqqa qisadi (son bo'lmasa — o'rta).
  static double clampFraction(double f) => f.isFinite ? f.clamp(minFraction, maxFraction) : center;

  /// Enlik [width] piksel bo'lgan rasmda chiziq ustuni: chap bet `[0, x)`,
  /// o'ng bet `[x, width)`. Ikkala bet kamida 1 piksel.
  static int splitColumn(int width, double fraction) {
    if (width < 2) return 1;
    final x = (width * clampFraction(fraction)).round();
    return x.clamp(1, width - 1);
  }

  /// Fon isolate'da bo'ladi: natija — chap va o'ng sahifa (JPEG, [outDir] da).
  static Future<(DocScanPage, DocScanPage)> splitInBackground(
    String path, {
    required String outDir,
    required String stem,
    double fraction = center,
    int turns = 0,
    int quality = 85,
  }) => Isolate.run(
    () => splitSync(path, outDir: outDir, stem: stem, fraction: fraction, turns: turns, quality: quality),
  );

  /// Sinxron (isolate ichida yoki testda). Xato — [BookSplitException].
  static (DocScanPage, DocScanPage) splitSync(
    String path, {
    required String outDir,
    required String stem,
    double fraction = center,
    int turns = 0,
    int quality = 85,
  }) {
    img.Image? src;
    try {
      src = img.decodeImage(File(path).readAsBytesSync());
    } catch (_) {
      src = null;
    }
    if (src == null || src.width < 2 || src.height < 1) throw const BookSplitException('decode');
    if (src.exif.imageIfd.hasOrientation && src.exif.imageIfd.orientation != 1) src = img.bakeOrientation(src);
    final t = ((turns % 4) + 4) % 4;
    if (t != 0) src = img.copyRotate(src, angle: 90 * t);
    final x = splitColumn(src.width, fraction);
    final left = img.copyCrop(src, x: 0, y: 0, width: x, height: src.height);
    final right = img.copyCrop(src, x: x, y: 0, width: src.width - x, height: src.height);
    return (_write(left, '$outDir/${stem}_l.jpg', quality), _write(right, '$outDir/${stem}_r.jpg', quality));
  }

  static DocScanPage _write(img.Image page, String outPath, int quality) {
    final bytes = img.encodeJpg(page, quality: quality.clamp(1, 100), chroma: img.JpegChroma.yuv420);
    final part = File('$outPath.part');
    try {
      part.writeAsBytesSync(bytes, flush: true);
      part.renameSync(outPath);
    } on FileSystemException {
      try {
        part.deleteSync();
      } catch (_) {}
      throw const BookSplitException('write');
    }
    return DocScanPage(path: outPath, width: page.width, height: page.height, bytes: bytes.length);
  }

  /// Ekrandagi chiziq (rasm ko'rinib turgan qutida, [boxWidth] pt) → ulush.
  static double fractionAt(double dx, double boxWidth) => boxWidth <= 0 ? center : clampFraction(dx / boxWidth);

  /// Ikki betning ulushi bir-biriga yaqinmi (chiziq "o'rtada" deyish uchun, ±1 %).
  static bool isCentered(double fraction) => (fraction - center).abs() < 0.01;
}

/// Yoyilmani bo'lib bo'lmadi: `decode` (rasm o'qilmadi), `write`.
class BookSplitException implements Exception {
  const BookSplitException(this.code);

  final String code;

  @override
  String toString() => 'BookSplitException($code)';
}
