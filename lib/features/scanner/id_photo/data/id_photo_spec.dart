import 'dart:math' as math;

/// Hujjat uchun surat o'lchami (CamScanner'dagi "ID foto yaratkich",
/// 2026-11-24). [headRatio] — boshning (tepasidan iyakkacha) surat
/// balandligidagi ulushi, [topRatio] — bosh tepasidan surat chetigacha
/// bo'sh joy ulushi (talablar: pasport 3,5×4,5 — bosh 32–36 mm, AQSh 2×2 —
/// 25–35 mm; 3×4 va 4×6 — odatdagi hujjat suratlari).
enum IdPhotoSize {
  s3x4(30, 40, 0.62, 0.1),
  s35x45(35, 45, 0.75, 0.08),
  s5x5(51, 51, 0.6, 0.12),
  s4x6(40, 60, 0.55, 0.12);

  const IdPhotoSize(this.widthMm, this.heightMm, this.headRatio, this.topRatio);

  final double widthMm;
  final double heightMm;
  final double headRatio;
  final double topRatio;

  /// Eni / bo'yi.
  double get aspect => widthMm / heightMm;

  /// Chop etish aniqligi — 300 dpi.
  static const dpi = 300.0;

  static int mmToPx(double mm) => (mm / 25.4 * dpi).round();

  int get widthPx => mmToPx(widthMm);
  int get heightPx => mmToPx(heightMm);
}

/// Suratning fon rangi (ARGB). Oq — ko'p hujjatlar uchun; och ko'k va
/// kulrang — ba'zi idoralar talabi.
enum IdPhotoBackground {
  white(0xFFFFFFFF),
  blue(0xFFDCE9F7),
  grey(0xFFE4E6EA);

  const IdPhotoBackground(this.argb);

  final int argb;

  int get r => (argb >> 16) & 0xFF;
  int get g => (argb >> 8) & 0xFF;
  int get b => argb & 0xFF;
}

/// Chop etish varag'i: A4 (210×297 mm) yoki surat qog'ozi 10×15 sm.
enum IdPhotoSheet {
  a4(210, 297),
  p10x15(100, 150);

  const IdPhotoSheet(this.widthMm, this.heightMm);

  final double widthMm;
  final double heightMm;

  int get widthPx => IdPhotoSize.mmToPx(widthMm);
  int get heightPx => IdPhotoSize.mmToPx(heightMm);
}

/// Varaqdagi surat o'rni (mm, chap yuqori boshlang'ich).
typedef PhotoSlot = ({double x, double y});

/// Chop etish varag'i rejasi: varaq chetidan [marginMm], suratlar orasi
/// [gapMm]; to'r varaq o'rtasida. Har surat HAQIQIY o'lchamda (100 %
/// masshtabda chop etilsa — o'z o'lchamida).
abstract final class IdPhotoSheetLayout {
  static const marginMm = 6.0;
  static const gapMm = 3.0;

  static List<PhotoSlot> slots(IdPhotoSize size, IdPhotoSheet sheet, {int? limit}) {
    int fit(double room, double item) => math.max(0, ((room - 2 * marginMm + gapMm) / (item + gapMm)).floor());
    final cols = fit(sheet.widthMm, size.widthMm);
    final rows = fit(sheet.heightMm, size.heightMm);
    if (cols == 0 || rows == 0) return const [];
    final gridW = cols * size.widthMm + (cols - 1) * gapMm;
    final gridH = rows * size.heightMm + (rows - 1) * gapMm;
    final x0 = (sheet.widthMm - gridW) / 2;
    final y0 = (sheet.heightMm - gridH) / 2;
    final out = <PhotoSlot>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (limit != null && out.length >= limit) return out;
        out.add((x: x0 + c * (size.widthMm + gapMm), y: y0 + r * (size.heightMm + gapMm)));
      }
    }
    return out;
  }

  /// Varaqqa nechta surat sig'adi.
  static int count(IdPhotoSize size, IdPhotoSheet sheet) => slots(size, sheet).length;
}
