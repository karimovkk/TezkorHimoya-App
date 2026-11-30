import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/features/scanner/id_photo/data/id_photo_spec.dart';

/// Bitta surat yasash ishi (isolate'ga uzatiladi — faqat oddiy qiymatlar).
/// [left], [top], [cropWidth], [cropHeight] — kesish qismi manba piksellarida
/// (rasm chetidan chiqishi mumkin). [maskPath] — odam niqobi (PNG, alfa —
/// odam), bo'lmasa fon almashtirilmaydi, faqat rasmdan tashqari joy to'ladi.
class IdPhotoJob {
  const IdPhotoJob({
    required this.imagePath,
    required this.maskPath,
    required this.left,
    required this.top,
    required this.cropWidth,
    required this.cropHeight,
    required this.size,
    required this.background,
    required this.outPath,
  });

  final String imagePath;
  final String? maskPath;
  final double left;
  final double top;
  final double cropWidth;
  final double cropHeight;
  final IdPhotoSize size;
  final IdPhotoBackground background;
  final String outPath;
}

/// Yasalgan fayl: yo'li va o'lchami (piksel).
typedef IdPhotoFile = ({String path, int width, int height, int bytes});

/// Hujjat surati va chop etish varag'i (300 dpi JPEG). Hammasi fon
/// isolate'da; xotirada manba (≤ 2000 px) va natija.
abstract final class IdPhotoRender {
  static Future<IdPhotoFile> photoInBackground(IdPhotoJob job) => Isolate.run(() => photoSync(job));

  static IdPhotoFile photoSync(IdPhotoJob job) {
    final src = _decode(job.imagePath);
    final mask = job.maskPath == null ? null : _decodeMask(job.maskPath!, src.width, src.height);
    final ow = job.size.widthPx;
    final oh = job.size.heightPx;
    final out = img.Image(width: ow, height: oh, numChannels: 3);
    final bg = job.background;
    final kx = job.cropWidth / ow;
    final ky = job.cropHeight / oh;
    final sw = src.width, sh = src.height;
    final rgb = src.getBytes(order: img.ChannelOrder.rgb);
    for (var oy = 0; oy < oh; oy++) {
      final sy = job.top + (oy + 0.5) * ky - 0.5;
      for (var ox = 0; ox < ow; ox++) {
        final sx = job.left + (ox + 0.5) * kx - 0.5;
        double r = bg.r.toDouble(), g = bg.g.toDouble(), b = bg.b.toDouble();
        if (sx > -1 && sy > -1 && sx < sw && sy < sh) {
          final x0 = sx.floor(), y0 = sy.floor();
          final fx = sx - x0, fy = sy - y0;
          double pr = 0, pg = 0, pb = 0, pa = 0, weight = 0;
          for (var j = 0; j < 2; j++) {
            final yy = y0 + j;
            if (yy < 0 || yy >= sh) continue;
            final wy = j == 0 ? 1 - fy : fy;
            for (var i = 0; i < 2; i++) {
              final xx = x0 + i;
              if (xx < 0 || xx >= sw) continue;
              final w = (i == 0 ? 1 - fx : fx) * wy;
              if (w <= 0) continue;
              final k = (yy * sw + xx) * 3;
              pr += rgb[k] * w;
              pg += rgb[k + 1] * w;
              pb += rgb[k + 2] * w;
              pa += (mask == null ? 255 : mask[yy * sw + xx]) * w;
              weight += w;
            }
          }
          if (weight > 0) {
            // Rasm chetida (bir tomoni tashqarida) fon bilan silliq qo'shiladi.
            final a = (pa / weight / 255) * math.min(1.0, weight);
            r = bg.r + (pr / weight - bg.r) * a;
            g = bg.g + (pg / weight - bg.g) * a;
            b = bg.b + (pb / weight - bg.b) * a;
          }
        }
        out.setPixelRgb(ox, oy, r.round().clamp(0, 255), g.round().clamp(0, 255), b.round().clamp(0, 255));
      }
    }
    return _write(out, job.outPath, quality: 92);
  }

  /// Chop etish varag'i: [photoPath] ([size] o'lchamdagi surat) [sheet] ga
  /// to'r bo'lib, har biri atrofida qirqish uchun ingichka kulrang chiziq.
  /// [limit] — ko'pi bilan shuncha nusxa.
  static Future<IdPhotoFile> sheetInBackground(
    String photoPath, {
    required IdPhotoSize size,
    required IdPhotoSheet sheet,
    required String outPath,
    int? limit,
  }) => Isolate.run(() => sheetSync(photoPath, size: size, sheet: sheet, outPath: outPath, limit: limit));

  static IdPhotoFile sheetSync(
    String photoPath, {
    required IdPhotoSize size,
    required IdPhotoSheet sheet,
    required String outPath,
    int? limit,
  }) {
    var photo = _decode(photoPath);
    final pw = size.widthPx, ph = size.heightPx;
    if (photo.width != pw || photo.height != ph) {
      photo = img.copyResize(photo, width: pw, height: ph, interpolation: img.Interpolation.cubic);
    }
    final page = img.Image(width: sheet.widthPx, height: sheet.heightPx, numChannels: 3);
    img.fill(page, color: img.ColorRgb8(255, 255, 255));
    final slots = IdPhotoSheetLayout.slots(size, sheet, limit: limit);
    if (slots.isEmpty) throw const IdPhotoException('layout');
    final line = img.ColorRgb8(200, 200, 200);
    for (final s in slots) {
      final x = IdPhotoSize.mmToPx(s.x);
      final y = IdPhotoSize.mmToPx(s.y);
      img.compositeImage(page, photo, dstX: x, dstY: y);
      img.drawRect(page, x1: x - 1, y1: y - 1, x2: x + pw, y2: y + ph, color: line);
    }
    return _write(page, outPath, quality: 90);
  }

  static img.Image _decode(String path) {
    img.Image? out;
    try {
      out = img.decodeImage(File(path).readAsBytesSync());
    } catch (_) {
      out = null;
    }
    if (out == null || out.width < 1 || out.height < 1) throw const IdPhotoException('read');
    if (out.exif.imageIfd.hasOrientation && out.exif.imageIfd.orientation != 1) out = img.bakeOrientation(out);
    return out.numChannels == 3 && out.format == img.Format.uint8 ? out : out.convert(numChannels: 3);
  }

  /// Niqob — har piksel uchun 0…255 (odam). Alfa kanali bo'lsa — u, bo'lmasa
  /// yorqinlik. Rasm o'lchamiga keltiriladi.
  static Uint8List _decodeMask(String path, int width, int height) {
    img.Image? m;
    try {
      m = img.decodePng(File(path).readAsBytesSync());
    } catch (_) {
      m = null;
    }
    if (m == null) throw const IdPhotoException('read');
    if (m.width != width || m.height != height) {
      m = img.copyResize(m, width: width, height: height, interpolation: img.Interpolation.linear);
    }
    final out = Uint8List(width * height);
    final alpha = m.hasAlpha;
    var i = 0;
    for (final p in m) {
      out[i++] = (alpha ? p.aNormalized * 255 : p.luminanceNormalized * 255).round().clamp(0, 255);
    }
    return out;
  }

  static IdPhotoFile _write(img.Image image, String outPath, {required int quality}) {
    final bytes = img.encodeJpg(image, quality: quality, chroma: img.JpegChroma.yuv444);
    final part = File('$outPath.part');
    try {
      part.writeAsBytesSync(bytes, flush: true);
      part.renameSync(outPath);
    } on FileSystemException {
      try {
        part.deleteSync();
      } catch (_) {}
      throw const IdPhotoException('write');
    }
    return (path: outPath, width: image.width, height: image.height, bytes: bytes.length);
  }
}

/// Surat bilan ishlashdagi xato: `read` (rasm o'qilmadi), `no_person` (odam
/// topilmadi), `unavailable` (fonni almashtirish yo'q), `layout`, `write`.
class IdPhotoException implements Exception {
  const IdPhotoException(this.code);

  final String code;

  @override
  String toString() => 'IdPhotoException($code)';
}
