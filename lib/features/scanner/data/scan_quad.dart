import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart' show immutable;

/// Sahifani kesish to'rtburchagi: 4 burchak rasmga nisbatan (0…1, chap yuqori
/// boshlang'ich) — chap yuqori, o'ng yuqori, o'ng past, chap past. Burchaklar
/// rasmning o'z (burilmagan) piksellarida; ekranda burilish alohida.
@immutable
class ScanQuad {
  const ScanQuad(this.tl, this.tr, this.br, this.bl);

  /// Butun rasm.
  static const full = ScanQuad(Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1));

  final Offset tl;
  final Offset tr;
  final Offset br;
  final Offset bl;

  /// Soat yo'nalishida: chap yuqori, o'ng yuqori, o'ng past, chap past.
  List<Offset> get points => [tl, tr, br, bl];

  /// [i]-burchak (0…3) almashtirilgan nusxa.
  ScanQuad withPoint(int i, Offset p) => switch (i) {
    0 => ScanQuad(p, tr, br, bl),
    1 => ScanQuad(tl, p, br, bl),
    2 => ScanQuad(tl, tr, p, bl),
    _ => ScanQuad(tl, tr, br, p),
  };

  static ScanQuad of(List<Offset> p) => ScanQuad(p[0], p[1], p[2], p[3]);

  /// Hamma burchak 0…1 ichida.
  ScanQuad clamped() => of([for (final p in points) Offset(p.dx.clamp(0.0, 1.0), p.dy.clamp(0.0, 1.0))]);

  /// [other] bilan deyarli bir xil (har burchak [eps] dan yaqin).
  bool near(ScanQuad other, [double eps = 0.002]) {
    final a = points, b = other.points;
    for (var i = 0; i < 4; i++) {
      if ((a[i] - b[i]).distance > eps) return false;
    }
    return true;
  }

  /// Butun rasmga teng (kesilmaydi).
  bool get isFull => near(full);

  /// Qavariq va burchaklari soat yo'nalishida (o'z-o'zini kesmaydi) — [w]×[h]
  /// rasmda (nisbat tomonlar uzunligiga ta'sir qiladi).
  bool convexOn(double w, double h) {
    final p = [for (final q in points) Offset(q.dx * w, q.dy * h)];
    var sign = 0;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4], c = p[(i + 2) % 4];
      final cross = (b.dx - a.dx) * (c.dy - b.dy) - (b.dy - a.dy) * (c.dx - b.dx);
      if (cross.abs() < 1e-9) return false;
      final s = cross > 0 ? 1 : -1;
      if (sign == 0) {
        sign = s;
      } else if (s != sign) {
        return false;
      }
    }
    // Ekran koordinatalarida (y pastga) soat yo'nalishi — musbat.
    return sign > 0;
  }

  /// Maydon (rasm maydoniga nisbatan, 0…1).
  double get area {
    final p = points;
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4];
      s += a.dx * b.dy - b.dx * a.dy;
    }
    return s.abs() / 2;
  }

  /// Kesib bo'ladimi: qavariq, rasmning ≥ 2 % i va har tomoni ≥ 24 px.
  bool validOn(Size image) {
    final w = image.width <= 0 ? 1.0 : image.width;
    final h = image.height <= 0 ? 1.0 : image.height;
    if (!convexOn(w, h) || area < 0.02) return false;
    final p = [for (final q in points) Offset(q.dx * w, q.dy * h)];
    for (var i = 0; i < 4; i++) {
      if ((p[i] - p[(i + 1) % 4]).distance < 24) return false;
    }
    return true;
  }

  /// Ikki to'rtburchak orasida (animatsiya uchun).
  static ScanQuad lerp(ScanQuad a, ScanQuad b, double t) =>
      of([for (var i = 0; i < 4; i++) Offset.lerp(a.points[i], b.points[i], t)!]);

  /// Piksellarda: `[tlx, tly, trx, try, brx, bry, blx, bly]` ([w]×[h] rasm).
  List<double> toPixels(int w, int h) => [
    for (final p in points) ...[p.dx * w, p.dy * h],
  ];

  /// Kanal/xotira ko'rinishi: `[tlx, tly, trx, try, brx, bry, blx, bly]` (0…1).
  List<double> toList() => [
    for (final p in points) ...[p.dx, p.dy],
  ];

  /// [raw] — 8 ta son (0…1); noto'g'ri bo'lsa — null.
  static ScanQuad? fromList(Object? raw) {
    if (raw is! List || raw.length != 8) return null;
    final v = <double>[];
    for (final x in raw) {
      if (x is! num || !x.isFinite) return null;
      v.add(x.toDouble().clamp(0.0, 1.0));
    }
    return ScanQuad(Offset(v[0], v[1]), Offset(v[2], v[3]), Offset(v[4], v[5]), Offset(v[6], v[7]));
  }

  /// Ichki chegara — burchaklar orasidagi eng qisqa masofa (0…1 birlikda).
  double get minSide {
    final p = points;
    var m = double.infinity;
    for (var i = 0; i < 4; i++) {
      m = math.min(m, (p[i] - p[(i + 1) % 4]).distance);
    }
    return m;
  }

  @override
  bool operator ==(Object other) =>
      other is ScanQuad && other.tl == tl && other.tr == tr && other.br == br && other.bl == bl;

  @override
  int get hashCode => Object.hash(tl, tr, br, bl);

  @override
  String toString() => 'ScanQuad(${toList().map((v) => v.toStringAsFixed(3)).join(', ')})';
}
