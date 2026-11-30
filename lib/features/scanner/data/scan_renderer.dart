import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart' show DocScanPage;
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_burner.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';

/// Bitta sahifani tayyorlash (fon isolate'ga faqat oddiy qiymatlar ketadi).
class ScanRenderSpec {
  const ScanRenderSpec({
    required this.source,
    required this.outPath,
    this.quad,
    this.filter = ScanFilter.original,
    this.turns = 0,
    this.maxSide = 2500,
    this.quality = 80,
    this.overlay = ScanOverlay.empty,
    this.texts = const {},
    this.watermarkText,
    this.baseOutPath,
  });

  /// Manba rasm (JPEG yoki PNG).
  final String source;

  /// Natija JPEG (avval `<yo'l>.part` ga yoziladi).
  final String outPath;

  /// Kesish: 8 son (0…1, manba rasmga nisbatan); null — butun rasm.
  final List<double>? quad;
  final ScanFilter filter;

  /// Piksellarga "pishiriladigan" burilish (JPG sifatida ulashish); PDF uchun — 0.
  final int turns;

  /// Natijaning uzun tomoni (piksel).
  final int maxSide;

  /// JPEG sifati (1…100).
  final int quality;

  /// «Sozlash» va belgilar (filtrdan keyin, burilishdan oldin).
  final ScanOverlay overlay;

  /// Matn belgilari rasmlari (belgi id →) — asosiy isolate'da chizilgan
  /// ([ScanTextRasterizer]); imzolar fayldan shu yerda o'qiladi.
  final Map<int, ScanRaster> texts;
  final ScanRaster? watermarkText;

  /// Belgilar bo'lsa — belgilarsiz nusxa ham shu yerga yoziladi (tahrir
  /// paneli ostidagi rasm; burilishsiz).
  final String? baseOutPath;
}

/// Sahifani tayyorlab bo'lmadi: `decode` (manba o'qilmadi), `write`.
class ScanRenderException implements Exception {
  const ScanRenderException(this.code);

  final String code;

  @override
  String toString() => 'ScanRenderException($code)';
}

/// Sahifa tahririni (kesish, filtr, sozlash, belgilar, burish) to'liq o'lchamdagi JPEG'ga
/// aylantiradi — fon isolate'da, bittadan (iPhone 11 Pro xotirasi: bir vaqtda
/// bitta varaq piksellari). Manba fayl o'zgarmaydi — tahrir istalgan payt
/// qaytariladi. Testlarda soxtasi ([scanRendererProvider]).
class ScanRenderer {
  ScanRenderer({bool? inline}) : _inline = inline ?? Platform.environment.containsKey('FLUTTER_TEST');

  /// Isolate'siz, shu oqimda (widget testlari: soxta vaqtda isolate javobi kelmaydi).
  final bool _inline;

  Future<DocScanPage> render(ScanRenderSpec spec) =>
      _inline ? Future.sync(() => renderSync(spec)) : Isolate.run(() => renderSync(spec));

  /// Sinxron (isolate ichida yoki testda).
  static DocScanPage renderSync(ScanRenderSpec s) {
    final Uint8List bytes;
    try {
      bytes = File(s.source).readAsBytesSync();
    } on FileSystemException {
      throw const ScanRenderException('decode');
    }
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) throw const ScanRenderException('decode');
    if (decoded.exif.imageIfd.hasOrientation && decoded.exif.imageIfd.orientation != 1) {
      decoded = img.bakeOrientation(decoded);
    }
    final rgb = decoded.getBytes(order: img.ChannelOrder.rgb);
    var px = ScanPixels(decoded.width, decoded.height, 3, rgb);
    decoded = null;
    final quad = s.quad;
    if (quad != null && quad.length == 8) {
      final q = [for (var i = 0; i < 8; i++) quad[i] * (i.isEven ? px.width : px.height)];
      final size = ScanImageOps.warpSize(q, maxSide: s.maxSide);
      px = ScanImageOps.warp(px, q, size.width, size.height);
    } else if (math.max(px.width, px.height) > s.maxSide) {
      px = ScanImageOps.downscale(px, s.maxSide);
    }
    ScanImageOps.apply(px, s.filter);
    final o = s.overlay;
    ScanImageOps.adjust(px, o.adjust);
    if (o.hasMarks) {
      final basePath = s.baseOutPath;
      if (basePath != null) _write(_encode(px, s.quality), basePath);
      ScanMarkBurner.burn(
        px,
        marks: o.marks,
        watermark: o.watermark,
        texts: s.texts,
        watermarkText: s.watermarkText,
        signs: loadSigns(o.marks),
      );
    }
    px = ScanImageOps.rotate(px, s.turns);
    final out = _encode(px, s.quality);
    _write(out, s.outPath);
    return DocScanPage(path: s.outPath, width: px.width, height: px.height, bytes: out.length);
  }

  static Uint8List _encode(ScanPixels px, int quality) => img.encodeJpg(
    img.Image.fromBytes(
      width: px.width,
      height: px.height,
      bytes: px.data.buffer,
      bytesOffset: px.data.offsetInBytes,
      numChannels: 3,
    ),
    quality: quality.clamp(1, 100),
    chroma: img.JpegChroma.yuv420,
  );

  static void _write(Uint8List bytes, String path) {
    final part = File('$path.part');
    try {
      part.writeAsBytesSync(bytes, flush: true);
      part.renameSync(path);
    } on FileSystemException {
      try {
        part.deleteSync();
      } catch (_) {}
      throw const ScanRenderException('write');
    }
  }

  /// Imzo PNG'lari (fayl yo'li →; o'qilmagani tashlanadi — belgi chizilmaydi).
  /// Juda katta rasm 1600 px gacha kichraytiriladi.
  static Map<String, ScanRaster> loadSigns(List<ScanMark> marks) {
    final out = <String, ScanRaster>{};
    for (final m in marks) {
      if (m is! ScanSignMark || out.containsKey(m.path)) continue;
      try {
        var im = img.decodePng(File(m.path).readAsBytesSync());
        if (im == null || im.width <= 0 || im.height <= 0) continue;
        if (math.max(im.width, im.height) > 1600) {
          im = im.width >= im.height ? img.copyResize(im, width: 1600) : img.copyResize(im, height: 1600);
        }
        if (im.numChannels != 4) im = im.convert(numChannels: 4);
        final rgba = im.getBytes(order: img.ChannelOrder.rgba);
        out[m.path] = ScanRaster(im.width, im.height, Uint8List.fromList(rgba));
      } catch (_) {}
    }
    return out;
  }
}
