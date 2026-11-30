import 'dart:math' as math;
import 'dart:typed_data';

/// Belgilarning umumiy geometriyasi — ekrandagi chizish ham, fon isolate'dagi
/// "pishirish" ham AYNAN shu funksiyalardan foydalanadi (ko'rinish va natija
/// bir xil bo'lsin). Hammasi mutlaq birliklarda (sahifa eni [w], bo'yi [h]):
/// ekranda — nuqta (pt), isolate'da — piksel.
abstract final class ScanMarkGeometry {
  /// Qo'l chizig'i nuqtalari (0…1) → silliq siniq chiziq (mutlaq birlikda,
  /// `[x0, y0, x1, y1, …]`): qo'shni nuqtalar o'rtalari orqali kvadratik egri
  /// (nuqta — boshqaruvchi), har egri [step] uzunlikdagi bo'laklarga bo'linadi.
  /// Bitta nuqta — o'zi (chizilganda nuqta bo'ladi).
  static Float64List flatten(List<double> points, double w, double h, {double step = 3}) {
    final n = points.length ~/ 2;
    if (n == 0) return Float64List(0);
    double x(int i) => points[i * 2] * w;
    double y(int i) => points[i * 2 + 1] * h;
    if (n == 1) return Float64List.fromList([x(0), y(0), x(0), y(0)]);
    if (n == 2) return Float64List.fromList([x(0), y(0), x(1), y(1)]);
    final out = <double>[x(0), y(0)];
    var px = (x(0) + x(1)) / 2, py = (y(0) + y(1)) / 2;
    out
      ..add(px)
      ..add(py);
    for (var i = 1; i < n - 1; i++) {
      final cx = x(i), cy = y(i);
      final ex = (x(i) + x(i + 1)) / 2, ey = (y(i) + y(i + 1)) / 2;
      final len =
          math.sqrt((cx - px) * (cx - px) + (cy - py) * (cy - py)) +
          math.sqrt((ex - cx) * (ex - cx) + (ey - cy) * (ey - cy));
      final k = (len / step).ceil().clamp(1, 24);
      for (var j = 1; j <= k; j++) {
        final t = j / k, u = 1 - t;
        out
          ..add(u * u * px + 2 * u * t * cx + t * t * ex)
          ..add(u * u * py + 2 * u * t * cy + t * t * ey);
      }
      px = ex;
      py = ey;
    }
    out
      ..add(x(n - 1))
      ..add(y(n - 1));
    return Float64List.fromList(out);
  }

  /// O'q: tanasi va uchidagi ikki qanot — bo'laklar `(x0, y0, x1, y1)`.
  /// [stroke] — chiziq qalinligi, [unit] — sahifa eni (uchi kamida uning 2,5 %).
  static List<(double, double, double, double)> arrow(
    double ax,
    double ay,
    double bx,
    double by,
    double stroke,
    double unit,
  ) {
    final dx = bx - ax, dy = by - ay;
    final len = math.sqrt(dx * dx + dy * dy);
    final out = [(ax, ay, bx, by)];
    if (len < 1e-6) return out;
    final head = math.min(len * 0.45, math.max(stroke * 4.5, unit * 0.025));
    final base = math.atan2(dy, dx);
    for (final s in const [-1, 1]) {
      final a = base + math.pi + s * 0.5;
      out.add((bx, by, bx + math.cos(a) * head, by + math.sin(a) * head));
    }
    return out;
  }

  /// To'rtburchak ramka: 4 tomon.
  static List<(double, double, double, double)> rect(double x0, double y0, double x1, double y1) {
    final l = math.min(x0, x1), r = math.max(x0, x1), t = math.min(y0, y1), b = math.max(y0, y1);
    return [(l, t, r, t), (r, t, r, b), (r, b, l, b), (l, b, l, t)];
  }

  /// Suv belgisi takrorlanganda har nusxaning markazi: burilgan to'r sahifa
  /// markazidan boshlanadi, qatorlar yarim qadamga siljigan; sahifaga tegmaydigan
  /// nusxalar tashlanadi. [tw], [th] — bitta nusxa o'lchami (mutlaq birlikda).
  static List<(double, double)> tiles(double w, double h, double tw, double th, double angle) {
    final px = tw + math.max(th * 1.6, w * 0.06);
    final py = th * 3.2;
    if (px <= 0 || py <= 0) return const [];
    final reach = math.sqrt(w * w + h * h) / 2 + math.max(tw, th);
    final nx = (reach / px).ceil() + 1, ny = (reach / py).ceil() + 1;
    final c = math.cos(angle), s = math.sin(angle);
    final half = (tw * c.abs() + th * s.abs()) / 2, halfY = (tw * s.abs() + th * c.abs()) / 2;
    final out = <(double, double)>[];
    for (var j = -ny; j <= ny; j++) {
      final shift = j.isOdd ? px / 2 : 0.0;
      for (var i = -nx; i <= nx; i++) {
        final u = i * px + shift, v = j * py;
        final x = w / 2 + u * c - v * s;
        final y = h / 2 + u * s + v * c;
        if (x + half < 0 || x - half > w || y + halfY < 0 || y - halfY > h) continue;
        out.add((x, y));
      }
    }
    return out;
  }

  /// Nuqtadan kesmagacha masofa.
  static double segmentDistance(double px, double py, double ax, double ay, double bx, double by) {
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    var t = len2 <= 1e-12 ? 0.0 : ((px - ax) * dx + (py - ay) * dy) / len2;
    if (t < 0) {
      t = 0;
    } else if (t > 1) {
      t = 1;
    }
    final qx = ax + t * dx - px, qy = ay + t * dy - py;
    return math.sqrt(qx * qx + qy * qy);
  }

  /// Nuqtadan siniq chiziqqacha eng qisqa masofa ([line] — `[x0, y0, x1, y1, …]`).
  static double polylineDistance(double px, double py, List<double> line) {
    if (line.length < 2) return double.infinity;
    if (line.length < 4) return math.sqrt(math.pow(px - line[0], 2) + math.pow(py - line[1], 2));
    var best = double.infinity;
    for (var i = 0; i + 3 < line.length; i += 2) {
      best = math.min(best, segmentDistance(px, py, line[i], line[i + 1], line[i + 2], line[i + 3]));
    }
    return best;
  }
}
