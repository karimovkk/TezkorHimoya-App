/// Sahifa ustidagi belgilar (CamScanner'dagi "Tahrirlash", 2026-11-24): imzo,
/// qalam, marker, matn, to'rtburchak, o'q, o'chirg'ich va suv belgisi.
///
/// Hammasi asl skan ustida alohida turadi ([ScanEdit] ichida) — istalgan
/// payt o'zgartiriladi yoki olib tashlanadi; PDF va JPG uchun fon isolate'da
/// piksellarga "pishiriladi" (`ScanMarkBurner`).
///
/// Koordinatalar sahifaga nisbatan (kesilgan va filtrlangan varaq, burilishdan
/// oldin): `x` — eni ulushi, `y` — bo'yi ulushi (0…1). Uzunliklar (chiziq
/// qalinligi, shrift, imzo eni) — sahifa ENI ulushida. Burchak — radian, soat
/// yo'nalishida (ekran koordinatalarida y pastga).
///
/// Sof Dart (Flutter'siz) — isolate'ga oddiy obyekt sifatida o'tadi.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable, listEquals;

/// Belgilar ranglari — hujjatga yoziladi (ilova mavzusiga bog'liq emas,
/// qorong'i temada ham o'zgarmaydi), ARGB.
abstract final class ScanInks {
  /// Brend ko'ki (logodagi).
  static const blue = 0xFF0055F0;

  /// Logodagi qora-kulrang — oddiy yozuv.
  static const ink = 0xFF1C1C20;

  /// To'q ko'k siyoh (imzo uchun — ruchka siyohi).
  static const navy = 0xFF1B2A6B;

  static const black = 0xFF0B0B0D;
  static const red = 0xFFD92D20;

  /// Marker (bo'yalgan joy ostidagi yozuv to'q qoladi — ko'paytirib aralashtiriladi).
  static const yellow = 0xFFFFD23F;

  /// Suv belgisi uchun yumshoq kulrang.
  static const gray = 0xFF8A8F99;

  /// Belgilash palitrasi.
  static const annotate = [blue, ink, red, yellow];

  /// Imzo ranglari ("siyoh", ko'k, qora).
  static const signature = [navy, blue, black];

  /// Suv belgisi ranglari.
  static const watermark = [gray, blue, red, ink];
}

/// Sozlash (filtr ustidan): yorqinlik va kontrast (-1…1), tiniqlik (0…1).
@immutable
class ScanAdjust {
  const ScanAdjust({this.brightness = 0, this.contrast = 0, this.detail = 0});

  static const none = ScanAdjust();

  /// Yangi skanga o'zi qo'yiladigan tiniqlik (2026-11-25, egasi: "rasmga tushirilgan narsani tiniq formatga
  /// o'tkazib berish kerak — matnlar ham"): yumshoq "unsharp mask", "Sozlash → Tiniqlik" bilan o'zgaradi.
  static const autoDetail = 0.8;

  final double brightness;
  final double contrast;
  final double detail;

  bool get isNone => brightness == 0 && contrast == 0 && detail == 0;

  /// Faqat yorqinlik va kontrast (rang matritsasi bilan aniq ko'rsatiladi).
  bool get hasTone => brightness != 0 || contrast != 0;

  /// Kontrast ko'paytuvchisi: -1 → 0,5×, 0 → 1×, 1 → 1,9×.
  double get contrastFactor => contrast >= 0 ? 1 + contrast * 0.9 : 1 + contrast * 0.5;

  /// Yorqinlik qo'shimchasi (0…1 shkalada): ±0,3.
  double get brightnessShift => brightness * 0.3;

  /// Bitta kanal: `((v/255 − 0,5)·c + 0,5 + b)·255` (0…255 ga qisiladi). Ekrandagi rang
  /// matritsasi ([toneMatrix]) bilan bir xil.
  int tone(int v) {
    final x = ((v / 255 - 0.5) * contrastFactor + 0.5 + brightnessShift) * 255;
    return x <= 0 ? 0 : (x >= 255 ? 255 : x.round());
  }

  /// 5×4 rang matritsasi (yorqinlik va kontrast) — `ColorFilter.matrix` uchun.
  List<double> toneMatrix() {
    final c = contrastFactor;
    final off = 255 * (0.5 * (1 - c) + brightnessShift);
    return [c, 0, 0, 0, off, 0, c, 0, 0, off, 0, 0, c, 0, off, 0, 0, 0, 1, 0];
  }

  ScanAdjust copyWith({double? brightness, double? contrast, double? detail}) => ScanAdjust(
    brightness: brightness ?? this.brightness,
    contrast: contrast ?? this.contrast,
    detail: detail ?? this.detail,
  );

  @override
  bool operator ==(Object other) =>
      other is ScanAdjust && other.brightness == brightness && other.contrast == contrast && other.detail == detail;

  @override
  int get hashCode => Object.hash(brightness, contrast, detail);

  @override
  String toString() => 'ScanAdjust($brightness, $contrast, $detail)';
}

/// Sahifadagi bitta belgi.
@immutable
sealed class ScanMark {
  const ScanMark(this.id);

  /// Sahifa ichida yagona.
  final int id;

  /// Shu belgi [dx], [dy] ga (sahifa ulushida) surilgan nusxasi.
  ScanMark moved(double dx, double dy);

  /// Boshqa id bilan nusxa (boshqa sahifaga ko'chirish uchun).
  ScanMark withId(int id);

  /// Sahifadagi chegarasi (0…1): [aspect] — sahifa bo'yi / eni.
  ScanBox boundsOn(double aspect);
}

/// Chiziq turi: [pen] — qalam, [marker] — shaffof bo'yoq (ostidagi yozuv
/// to'q qoladi), [erase] — o'chirg'ich (qog'oz rangida bo'yaydi).
enum ScanStrokeKind { pen, marker, erase }

/// Qo'lda chizilgan chiziq: nuqtalar `[x0, y0, x1, y1, …]` (0…1), silliq
/// egri bilan ulanadi (`ScanMarkGeometry.flatten`).
final class ScanStroke extends ScanMark {
  const ScanStroke({required int id, required this.kind, required this.argb, required this.width, required this.points})
    : super(id);

  final ScanStrokeKind kind;

  /// [ScanStrokeKind.erase] da e'tiborga olinmaydi (qog'oz rangi).
  final int argb;
  final double width;
  final List<double> points;

  int get pointCount => points.length ~/ 2;

  @override
  ScanStroke moved(double dx, double dy) => ScanStroke(
    id: id,
    kind: kind,
    argb: argb,
    width: width,
    points: [for (var i = 0; i < points.length; i++) points[i] + (i.isEven ? dx : dy)],
  );

  @override
  ScanStroke withId(int id) => ScanStroke(id: id, kind: kind, argb: argb, width: width, points: points);

  @override
  ScanBox boundsOn(double aspect) {
    var x0 = double.infinity, y0 = double.infinity, x1 = -double.infinity, y1 = -double.infinity;
    for (var i = 0; i + 1 < points.length; i += 2) {
      x0 = math.min(x0, points[i]);
      x1 = math.max(x1, points[i]);
      y0 = math.min(y0, points[i + 1]);
      y1 = math.max(y1, points[i + 1]);
    }
    if (x0 > x1) return const ScanBox(0, 0, 0, 0);
    final r = width / 2;
    final ry = aspect <= 0 ? r : r / aspect;
    return ScanBox(x0 - r, y0 - ry, x1 + r, y1 + ry);
  }

  @override
  bool operator ==(Object other) =>
      other is ScanStroke &&
      other.id == id &&
      other.kind == kind &&
      other.argb == argb &&
      other.width == width &&
      listEquals(other.points, points);

  @override
  int get hashCode => Object.hash(id, kind, argb, width, points.length, points.isEmpty ? 0 : points.first);
}

/// Shakl turi: [rect] — to'rtburchak ramka, [arrow] — o'q, [eraseRect] —
/// o'chirg'ich to'rtburchagi (qog'oz rangida to'ldiriladi).
enum ScanShapeKind { rect, arrow, eraseRect }

/// Ikki nuqta bilan berilgan shakl: to'rtburchakda — qarama-qarshi burchaklar,
/// o'qda — boshi ([x0], [y0]) va uchi ([x1], [y1]).
final class ScanShape extends ScanMark {
  const ScanShape({
    required int id,
    required this.kind,
    required this.argb,
    required this.width,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
  }) : super(id);

  final ScanShapeKind kind;
  final int argb;
  final double width;
  final double x0, y0, x1, y1;

  ScanShape withPoints(double ax, double ay, double bx, double by) =>
      ScanShape(id: id, kind: kind, argb: argb, width: width, x0: ax, y0: ay, x1: bx, y1: by);

  @override
  ScanShape moved(double dx, double dy) => withPoints(x0 + dx, y0 + dy, x1 + dx, y1 + dy);

  @override
  ScanShape withId(int id) => ScanShape(id: id, kind: kind, argb: argb, width: width, x0: x0, y0: y0, x1: x1, y1: y1);

  @override
  ScanBox boundsOn(double aspect) {
    final r = kind == ScanShapeKind.eraseRect ? 0.0 : width / 2;
    final ry = aspect <= 0 ? r : r / aspect;
    return ScanBox(math.min(x0, x1) - r, math.min(y0, y1) - ry, math.max(x0, x1) + r, math.max(y0, y1) + ry);
  }

  @override
  bool operator ==(Object other) =>
      other is ScanShape &&
      other.id == id &&
      other.kind == kind &&
      other.argb == argb &&
      other.width == width &&
      other.x0 == x0 &&
      other.y0 == y0 &&
      other.x1 == x1 &&
      other.y1 == y1;

  @override
  int get hashCode => Object.hash(id, kind, argb, width, x0, y0, x1, y1);
}

/// Belgi markazi, o'lchami va burchagi bo'lgan belgilar (matn, imzo).
sealed class ScanPlacedMark extends ScanMark {
  const ScanPlacedMark(super.id);

  double get cx;
  double get cy;
  double get angle;

  /// Sahifadagi eni (sahifa eni ulushida) va bo'yi (o'sha birlikda) — burilishsiz.
  double boxWidth();
  double boxHeight();

  /// Joyi, kattaligi ([scale] — joriyga nisbatan) va burchagi o'zgargan nusxa.
  ScanPlacedMark placed({double? cx, double? cy, double scale = 1, double? angle});

  @override
  ScanBox boundsOn(double aspect) {
    final w = boxWidth(), h = boxHeight();
    final c = math.cos(angle).abs(), s = math.sin(angle).abs();
    final hw = (w * c + h * s) / 2;
    final hh = (w * s + h * c) / 2;
    final hy = aspect <= 0 ? hh : hh / aspect;
    return ScanBox(cx - hw, cy - hy, cx + hw, cy + hy);
  }
}

/// Matn: markazi ([cx], [cy]), shrift o'lchami [size] (sahifa eni ulushida),
/// rangi va burchagi. Matn bir yoki bir necha qatorli.
final class ScanTextMark extends ScanPlacedMark {
  const ScanTextMark({
    required int id,
    required this.text,
    required this.argb,
    required this.size,
    required this.cx,
    required this.cy,
    this.angle = 0,
    this.extentW = 0,
    this.extentH = 0,
  }) : super(id);

  final String text;
  final int argb;
  final double size;
  @override
  final double cx;
  @override
  final double cy;
  @override
  final double angle;

  /// O'lchangan matn bloki (shrift o'lchamiga nisbatan): eni va bo'yi — tanlash
  /// ramkasi va chegarasi uchun (ekranda o'lchanadi; 0 — hali o'lchanmagan).
  final double extentW;
  final double extentH;

  @override
  double boxWidth() => (extentW > 0 ? extentW : math.max(1, text.length) * 0.56) * size;

  @override
  double boxHeight() => (extentH > 0 ? extentH : 1.25 * math.max(1, '\n'.allMatches(text).length + 1)) * size;

  ScanTextMark copyWith({String? text, int? argb, double? size, double? extentW, double? extentH}) => ScanTextMark(
    id: id,
    text: text ?? this.text,
    argb: argb ?? this.argb,
    size: size ?? this.size,
    cx: cx,
    cy: cy,
    angle: angle,
    extentW: extentW ?? this.extentW,
    extentH: extentH ?? this.extentH,
  );

  @override
  ScanTextMark placed({double? cx, double? cy, double scale = 1, double? angle}) => ScanTextMark(
    id: id,
    text: text,
    argb: argb,
    size: size * scale,
    cx: cx ?? this.cx,
    cy: cy ?? this.cy,
    angle: angle ?? this.angle,
    extentW: extentW,
    extentH: extentH,
  );

  @override
  ScanTextMark moved(double dx, double dy) => placed(cx: cx + dx, cy: cy + dy);

  @override
  ScanTextMark withId(int id) => ScanTextMark(
    id: id,
    text: text,
    argb: argb,
    size: size,
    cx: cx,
    cy: cy,
    angle: angle,
    extentW: extentW,
    extentH: extentH,
  );

  @override
  bool operator ==(Object other) =>
      other is ScanTextMark &&
      other.id == id &&
      other.text == text &&
      other.argb == argb &&
      other.size == size &&
      other.cx == cx &&
      other.cy == cy &&
      other.angle == angle;

  @override
  int get hashCode => Object.hash(id, text, argb, size, cx, cy, angle);
}

/// Imzo: shaffof fonli PNG ([path] — ko'rib chiqishning vaqtinchalik papkasida),
/// markazi, eni [width] (sahifa eni ulushida), [aspect] (rasm bo'yi / eni),
/// burchagi va ixtiyoriy rangi [tint] (null — chizilgandagi rangi).
final class ScanSignMark extends ScanPlacedMark {
  const ScanSignMark({
    required int id,
    required this.path,
    required this.aspect,
    required this.cx,
    required this.cy,
    required this.width,
    this.angle = 0,
    this.tint,
  }) : super(id);

  final String path;
  final double aspect;
  @override
  final double cx;
  @override
  final double cy;
  final double width;
  @override
  final double angle;
  final int? tint;

  @override
  double boxWidth() => width;

  @override
  double boxHeight() => width * aspect;

  ScanSignMark withTint(int? tint) =>
      ScanSignMark(id: id, path: path, aspect: aspect, cx: cx, cy: cy, width: width, angle: angle, tint: tint);

  @override
  ScanSignMark placed({double? cx, double? cy, double scale = 1, double? angle}) => ScanSignMark(
    id: id,
    path: path,
    aspect: aspect,
    cx: cx ?? this.cx,
    cy: cy ?? this.cy,
    width: width * scale,
    angle: angle ?? this.angle,
    tint: tint,
  );

  @override
  ScanSignMark moved(double dx, double dy) => placed(cx: cx + dx, cy: cy + dy);

  @override
  ScanSignMark withId(int id) =>
      ScanSignMark(id: id, path: path, aspect: aspect, cx: cx, cy: cy, width: width, angle: angle, tint: tint);

  @override
  bool operator ==(Object other) =>
      other is ScanSignMark &&
      other.id == id &&
      other.path == path &&
      other.aspect == aspect &&
      other.cx == cx &&
      other.cy == cy &&
      other.width == width &&
      other.angle == angle &&
      other.tint == tint;

  @override
  int get hashCode => Object.hash(id, path, aspect, cx, cy, width, angle, tint);
}

/// Suv belgisi (sahifada bittadan ko'p emas, hammasidan ustun): matn, rangi,
/// shrift o'lchami [size] (sahifa eni ulushida), quyuqligi [opacity] (0…1),
/// burchagi; [tiled] — butun sahifa bo'ylab takrorlanadi, aks holda bitta
/// ([cx], [cy] markazida).
@immutable
class ScanWatermark {
  const ScanWatermark({
    required this.text,
    this.argb = ScanInks.gray,
    this.size = 0.09,
    this.opacity = 0.3,
    this.angle = -math.pi / 6,
    this.tiled = false,
    this.cx = 0.5,
    this.cy = 0.5,
  });

  /// Matn uzunligi chegarasi.
  static const maxLength = 40;

  /// Shrift o'lchami va quyuqlik chegaralari (sozlash paneli).
  static const minSize = 0.04, maxSize = 0.16;
  static const minOpacity = 0.1, maxOpacity = 0.9;

  final String text;
  final int argb;
  final double size;
  final double opacity;
  final double angle;
  final bool tiled;
  final double cx;
  final double cy;

  bool get isEmpty => text.trim().isEmpty;

  ScanWatermark copyWith({
    String? text,
    int? argb,
    double? size,
    double? opacity,
    double? angle,
    bool? tiled,
    double? cx,
    double? cy,
  }) => ScanWatermark(
    text: text ?? this.text,
    argb: argb ?? this.argb,
    size: size ?? this.size,
    opacity: opacity ?? this.opacity,
    angle: angle ?? this.angle,
    tiled: tiled ?? this.tiled,
    cx: cx ?? this.cx,
    cy: cy ?? this.cy,
  );

  @override
  bool operator ==(Object other) =>
      other is ScanWatermark &&
      other.text == text &&
      other.argb == argb &&
      other.size == size &&
      other.opacity == opacity &&
      other.angle == angle &&
      other.tiled == tiled &&
      other.cx == cx &&
      other.cy == cy;

  @override
  int get hashCode => Object.hash(text, argb, size, opacity, angle, tiled, cx, cy);
}

/// Sahifadagi to'rtburchak chegara (0…1 ulushlarda).
@immutable
class ScanBox {
  const ScanBox(this.left, this.top, this.right, this.bottom);

  final double left, top, right, bottom;

  double get width => right - left;
  double get height => bottom - top;
  double get cx => (left + right) / 2;
  double get cy => (top + bottom) / 2;

  @override
  bool operator ==(Object other) =>
      other is ScanBox && other.left == left && other.top == top && other.right == right && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'ScanBox($left, $top, $right, $bottom)';
}

/// O'chirg'ich belgisimi (qog'oz rangida bo'yaladi).
bool scanMarkErases(ScanMark m) =>
    (m is ScanStroke && m.kind == ScanStrokeKind.erase) || (m is ScanShape && m.kind == ScanShapeKind.eraseRect);
