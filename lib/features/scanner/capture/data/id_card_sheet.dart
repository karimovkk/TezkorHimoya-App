import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart' show DocScanPage;

/// Kartaning bir tomoni: tik JPEG ([path]) va soat yo'nalishidagi chorak
/// burilishlar ([turns], 0…3).
class IdCardSide {
  const IdCardSide(this.path, {this.turns = 0});

  final String path;
  final int turns;
}

/// Varaqdagi to'rtburchak (mm yoki piksel), chap yuqori boshlang'ich.
typedef SheetBox = ({double x, double y, double w, double h});

/// ID karta varag'i (CamScanner'dagi "ID karta" rejimi, 2026-11-24): old va
/// orqa tomoni bitta A4 varaqda, HAQIQIY o'lchamda (ID-1: 85,6 × 53,98 mm),
/// biri ustida biri, orasida 12 mm; guruh varaq o'rtasida. 100 % masshtabda
/// chop etilsa, karta o'z o'lchamida chiqadi.
///
/// - Tomon rasmi o'z nisbatini saqlaydi: uzun tomoni 85,6 mm (tik karta —
///   tik turadi), hech qachon cho'zilmaydi.
/// - Burchaklari kartadagidek yumaloq (3,18 mm), atrofida ingichka kulrang
///   chiziq — oq karta oq varaqda ham ko'rinadi va qirqish oson.
/// - Varaq uzun tomoni [pageLongPx] piksel (skan sahifalari chegarasi) —
///   ≈ 214 dpi; JPEG, fon isolate'da ([composeInBackground]).
abstract final class IdCardSheet {
  static const pageWidthMm = 210.0;
  static const pageHeightMm = 297.0;

  /// ID-1 karta (ISO/IEC 7810): 85,60 × 53,98 mm, burchak radiusi 3,18 mm.
  static const cardLongMm = 85.6;
  static const cardShortMm = 53.98;
  static const cornerMm = 3.18;

  /// Ikki tomon orasidagi joy.
  static const gapMm = 12.0;

  /// Varaq uzun tomoni (piksel) va eni.
  static const pageLongPx = 2500;
  static int get pageWidthPx => (pageLongPx * pageWidthMm / pageHeightMm).round();

  /// Millimetrdagi piksellar.
  static double get pxPerMm => pageLongPx / pageHeightMm;

  /// Tomon qutisi (mm): rasm nisbati saqlanadi, uzun tomoni [cardLongMm].
  /// [width] × [height] — burilgandan keyingi rasm o'lchami.
  static ({double w, double h}) boxMm(int width, int height) {
    final w = math.max(1, width).toDouble();
    final h = math.max(1, height).toDouble();
    return w >= h ? (w: cardLongMm, h: cardLongMm * h / w) : (w: cardLongMm * w / h, h: cardLongMm);
  }

  /// Qutilarni varaqqa joylaydi (mm): ustma-ust, oralig'i [gapMm], guruh
  /// varaqning eni va bo'yi bo'yicha o'rtada.
  static List<SheetBox> placeMm(List<({double w, double h})> boxes) {
    if (boxes.isEmpty) return const [];
    final total = boxes.fold<double>(0, (s, b) => s + b.h) + gapMm * (boxes.length - 1);
    var y = (pageHeightMm - total) / 2;
    final out = <SheetBox>[];
    for (final b in boxes) {
      out.add((x: (pageWidthMm - b.w) / 2, y: y, w: b.w, h: b.h));
      y += b.h + gapMm;
    }
    return out;
  }

  /// Fon isolate'da yig'adi; natija — tayyor varaq (JPEG). Xato — [IdCardSheetException].
  static Future<DocScanPage> composeInBackground(List<IdCardSide> sides, {required String outPath, int quality = 80}) {
    final list = List<IdCardSide>.of(sides);
    return Isolate.run(() => composeSync(list, outPath: outPath, quality: quality));
  }

  /// Sinxron (isolate ichida yoki testda). Tomonlar bittadan o'qiladi (xotirada
  /// bir vaqtda bitta to'liq rasm).
  static DocScanPage composeSync(List<IdCardSide> sides, {required String outPath, int quality = 80}) {
    if (sides.isEmpty || sides.length > 2) throw ArgumentError.value(sides.length, 'sides');
    final pw = pageWidthPx;
    const ph = pageLongPx;
    final page = Uint8List(pw * ph * 3)..fillRange(0, pw * ph * 3, 255);
    final k = pxPerMm;
    // Har tomon o'qiladi va darhol o'z o'lchamiga kichraytiriladi (to'liq rasm
    // xotiradan ketadi), keyin ikkalasining balandligi ma'lum — joylanadi.
    final cards = <({Uint8List rgb, int w, int h, double wMm, double hMm})>[];
    for (final s in sides) {
      final src = _load(s);
      final box = boxMm(src.width, src.height);
      final w = math.max(1, (box.w * k).round());
      final h = math.max(1, (box.h * k).round());
      final scaled = img.copyResize(
        src,
        width: w,
        height: h,
        interpolation: src.width > w ? img.Interpolation.average : img.Interpolation.cubic,
      );
      final rgb = Uint8List.fromList(scaled.getBytes(order: img.ChannelOrder.rgb));
      roundCorners(rgb, w, h, radius: cornerMm * k, outline: math.max(2.0, k * 0.25));
      cards.add((rgb: rgb, w: w, h: h, wMm: box.w, hMm: box.h));
    }
    final boxes = placeMm([for (final c in cards) (w: c.wMm, h: c.hMm)]);
    for (var i = 0; i < cards.length; i++) {
      final c = cards[i];
      _blit(page, pw, c.rgb, c.w, c.h, (boxes[i].x * k).round(), (boxes[i].y * k).round());
    }
    final out = img.encodeJpg(
      img.Image.fromBytes(width: pw, height: ph, bytes: page.buffer, numChannels: 3),
      quality: quality.clamp(1, 100),
      chroma: img.JpegChroma.yuv420,
    );
    final part = File('$outPath.part');
    try {
      part.writeAsBytesSync(out, flush: true);
      part.renameSync(outPath);
    } on FileSystemException {
      try {
        part.deleteSync();
      } catch (_) {}
      throw const IdCardSheetException('write');
    }
    return DocScanPage(path: outPath, width: pw, height: ph, bytes: out.length);
  }

  /// Tomon rasmi: EXIF yo'nalishi va foydalanuvchi burishi qo'llangan.
  static img.Image _load(IdCardSide s) {
    final Uint8List bytes;
    try {
      bytes = File(s.path).readAsBytesSync();
    } on FileSystemException {
      throw const IdCardSheetException('decode');
    }
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) throw const IdCardSheetException('decode');
    if (decoded.exif.imageIfd.hasOrientation && decoded.exif.imageIfd.orientation != 1) {
      decoded = img.bakeOrientation(decoded);
    }
    final turns = s.turns % 4;
    if (turns != 0) decoded = img.copyRotate(decoded, angle: 90 * turns);
    return decoded;
  }

  /// Karta burchaklari yumaloq ([radius] px; tashqarisi oq, cheti silliq) va
  /// atrofida [outline] px kulrang chiziq. [rgb] — joyida o'zgaradi.
  static void roundCorners(Uint8List rgb, int w, int h, {required double radius, double outline = 2}) {
    final r = math.min(radius, math.min(w, h) / 2);
    const grey = 201; // #C9C9C9 — oq fonda yumshoq, chop etilganda ko'rinadi.
    final band = outline + 1.5;
    for (var y = 0; y < h; y++) {
      final nearY = y < r + band || y >= h - r - band;
      for (var x = 0; x < w; x++) {
        final nearX = x < r + band || x >= w - r - band;
        if (!nearX && !nearY) {
          x = math.max(x, (w - r - band).floor() - 1);
          continue;
        }
        // Chegaragacha masofa (piksel markazidan): burchakda — yoydan, boshqa joyda — eng yaqin tomondan.
        final px = x + 0.5, py = y + 0.5;
        final cx = px < r ? r : (px > w - r ? w - r : px);
        final cy = py < r ? r : (py > h - r ? h - r : py);
        final double inside;
        if (cx != px && cy != py) {
          inside = r - math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
        } else {
          inside = math.min(math.min(px, w - px), math.min(py, h - py));
        }
        final i = (y * w + x) * 3;
        if (inside <= 0) {
          rgb[i] = rgb[i + 1] = rgb[i + 2] = 255;
          continue;
        }
        // Chiziq: chegaradan [outline] gacha kulrang, cheti silliq; tashqari cheti oqqa so'nadi.
        final line = inside <= outline ? 1.0 : (inside < outline + 1 ? outline + 1 - inside : 0.0);
        final edge = inside < 1 ? inside : 1.0;
        if (line <= 0 && edge >= 1) continue;
        for (var c = 0; c < 3; c++) {
          final v = rgb[i + c].toDouble();
          final withLine = v + (grey - v) * line;
          rgb[i + c] = (255 + (withLine - 255) * edge).round().clamp(0, 255);
        }
      }
    }
  }

  /// [src] ni ([sw]×[sh], RGB) varaqqa ([dw] eni) ([x], [y]) joyiga ko'chiradi; chetdan chiqqani kesiladi.
  static void _blit(Uint8List dst, int dw, Uint8List src, int sw, int sh, int x, int y) {
    final dh = dst.length ~/ (dw * 3);
    for (var row = 0; row < sh; row++) {
      final ty = y + row;
      if (ty < 0 || ty >= dh) continue;
      final x0 = math.max(0, x);
      final x1 = math.min(dw, x + sw);
      if (x1 <= x0) continue;
      final from = (row * sw + (x0 - x)) * 3;
      dst.setRange((ty * dw + x0) * 3, (ty * dw + x1) * 3, src, from);
    }
  }
}

/// Varaqni yig'ib bo'lmadi: `decode` (tomon rasmi o'qilmadi), `write`.
class IdCardSheetException implements Exception {
  const IdCardSheetException(this.code);

  final String code;

  @override
  String toString() => 'IdCardSheetException($code)';
}
