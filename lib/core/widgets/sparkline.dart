import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Chiziq ko'rinishi.
enum SparkShape {
  /// Ma'lumot yo'q yoki hammasi 0 — xira kulrang tekis chiziq, doirasiz.
  empty,

  /// Hammasi bir xil (0 emas) — o'rtada tekis rangli chiziq va oxirida doira.
  flat,

  /// O'zgaradi — silliq egri chiziq va oxirida doira.
  curve,
}

/// Kichik trend chizig'i (sparkline; 2026-11-21, advokat bosh sahifasidagi
/// "Natijalarim" kartalari — namuna `design/references/image copy 49.png`):
/// bitta rangli (standart — brend ko'ki) silliq chiziq. Egri chiziq —
/// monoton kubik (Fritsch–Carlson): nuqtalar orasida yuqoriga yoki pastga
/// "toshib" ketmaydi, tekis joy tekis qoladi. Oxirgi nuqtada kichik doira
/// (karta rangidagi halqa bilan) — "hozir". O'qlar, yozuvlar, to'ldirish va
/// maslahat oynasi yo'q; qiymatlar oralig'i o'zidan (eng kichigi — pastda,
/// eng kattasi — tepada).
///
/// Animatsiya yo'q: bir marta chiziladi, qiymat yoki rang o'zgarsagina qayta
/// chiziladi — tinch turganda kadr so'ralmaydi. Ekran o'quvchidan yashirin
/// (ma'nosi kartaning yozuvida). O'lchami — ota vidjetdan (masalan,
/// `SizedBox(height: 20)` ichida butun en).
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    this.color,
    this.mutedColor,
    this.ringColor,
    this.strokeWidth = 2,
    this.dotRadius = 3,
    this.animate = false,
  });

  /// Bir marta chizilib chiqadi (2026-11-28, "Natijalarim" — "wow effekt"): chiziq chapdan o'ngga 0,9 s da
  /// tortiladi, oxirida doira paydo bo'ladi; keyin tinch (kadr yo'q). "Harakatni kamaytirish"da — darhol.
  final bool animate;

  /// Nuqtalar, eskisidan yangisiga (teng oraliqda).
  final List<num> values;

  /// Chiziq va doira (standart — `primary`).
  final Color? color;

  /// Ma'lumotsiz chiziq (standart — `outline`).
  final Color? mutedColor;

  /// Doira atrofidagi halqa — karta rangi (standart — `AppCard` foni).
  final Color? ringColor;
  final double strokeWidth;
  final double dotRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    CustomPaint paint(double progress) => CustomPaint(
      size: Size.infinite,
      painter: SparklinePainter(
        values: values,
        color: color ?? cs.primary,
        mutedColor: mutedColor ?? cs.outline,
        ringColor: ringColor ?? (dark ? cs.surfaceContainerLow : cs.surface),
        strokeWidth: strokeWidth,
        dotRadius: dotRadius,
        progress: progress,
      ),
    );
    if (!animate || reduceMotionOf(context)) return ExcludeSemantics(child: paint(1));
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => paint(t),
      ),
    );
  }
}

/// [Sparkline] chizuvchisi; geometriyasi testlar uchun ochiq.
class SparklinePainter extends CustomPainter {
  SparklinePainter({
    required this.values,
    required this.color,
    required this.mutedColor,
    required this.ringColor,
    this.strokeWidth = 2,
    this.dotRadius = 3,
    this.progress = 1,
  });

  final List<num> values;

  /// Chizilgan ulush (0–1): chiziq shu qadar, doira — oxirida (1 da to'liq).
  final double progress;
  final Color color;
  final Color mutedColor;
  final Color ringColor;
  final double strokeWidth;
  final double dotRadius;

  /// Doira atrofidagi halqa qalinligi.
  static const ring = 1.5;

  /// Ma'lumotsiz chiziq qalinligi.
  static const mutedStroke = 1.5;

  static SparkShape shapeOf(List<num> values) {
    if (values.isEmpty || values.every((v) => v == 0)) return SparkShape.empty;
    if (values.every((v) => v == values.first)) return SparkShape.flat;
    return SparkShape.curve;
  }

  /// Chiziq chetlardan shuncha ichkarida: doira (halqasi bilan) va chiziq
  /// qalinligi kesilmaydi.
  EdgeInsets get inset {
    final dot = dotRadius + ring;
    return EdgeInsets.fromLTRB(strokeWidth / 2, dot, dot, dot);
  }

  /// Nuqtalar: chapdan o'ngga teng oraliqda; eng kichik qiymat — pastki,
  /// eng kattasi — yuqori chegarada; hammasi bir xil bo'lsa — o'rtada.
  static List<Offset> pointsOf(List<num> values, Size size, EdgeInsets inset) {
    if (values.isEmpty) return const [];
    final left = inset.left;
    final top = inset.top;
    final w = math.max(0.0, size.width - inset.horizontal);
    final h = math.max(0.0, size.height - inset.vertical);
    // `reduce(math.min)` emas: `List<int>` ham keladi (birlashtiruvchi turi mos kelmaydi).
    var lo = values.first.toDouble();
    var hi = lo;
    for (final v in values) {
      lo = math.min(lo, v.toDouble());
      hi = math.max(hi, v.toDouble());
    }
    final span = hi - lo;
    final step = values.length > 1 ? w / (values.length - 1) : 0.0;
    return [
      for (var i = 0; i < values.length; i++)
        Offset(
          values.length > 1 ? left + step * i : left + w,
          span == 0 ? top + h / 2 : top + h * (1 - (values[i] - lo) / span),
        ),
    ];
  }

  /// Monoton kubik yo'l (Fritsch–Carlson): har bo'lak o'z ikki nuqtasi
  /// orasidagi balandlikdan chiqmaydi.
  static Path pathOf(List<Offset> p) {
    final path = Path();
    if (p.isEmpty) return path;
    path.moveTo(p.first.dx, p.first.dy);
    if (p.length == 1) return path;
    if (p.length == 2) return path..lineTo(p.last.dx, p.last.dy);
    final n = p.length;
    final d = [for (var i = 0; i < n - 1; i++) (p[i + 1].dy - p[i].dy) / (p[i + 1].dx - p[i].dx)];
    final m = List<double>.filled(n, 0);
    m[0] = d[0];
    m[n - 1] = d[n - 2];
    for (var i = 1; i < n - 1; i++) {
      m[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2;
    }
    for (var i = 0; i < n - 1; i++) {
      if (d[i] == 0) {
        m[i] = 0;
        m[i + 1] = 0;
        continue;
      }
      final a = m[i] / d[i];
      final b = m[i + 1] / d[i];
      final s = a * a + b * b;
      if (s > 9) {
        final t = 3 / math.sqrt(s);
        m[i] = t * a * d[i];
        m[i + 1] = t * b * d[i];
      }
    }
    for (var i = 0; i < n - 1; i++) {
      final h = p[i + 1].dx - p[i].dx;
      path.cubicTo(
        p[i].dx + h / 3,
        p[i].dy + m[i] * h / 3,
        p[i + 1].dx - h / 3,
        p[i + 1].dy - m[i + 1] * h / 3,
        p[i + 1].dx,
        p[i + 1].dy,
      );
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final shape = shapeOf(values);
    if (shape == SparkShape.empty) {
      final y = size.height / 2;
      canvas.drawLine(
        Offset(mutedStroke / 2, y),
        Offset(size.width - mutedStroke / 2, y),
        Paint()
          ..color = mutedColor
          ..strokeWidth = mutedStroke
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    final points = pointsOf(values, size, inset);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final k = progress.clamp(0.0, 1.0);
    if (points.length == 1) {
      final from = Offset(inset.left, points.first.dy);
      canvas.drawLine(from, Offset.lerp(from, points.first, k)!, line);
    } else if (k >= 1) {
      canvas.drawPath(pathOf(points), line);
    } else {
      // Chizilish: yo'lning boshidan [k] ulushi.
      for (final m in pathOf(points).computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * k), line);
      }
    }
    if (k < 0.85) return;
    // Doira oxirida yumshoq paydo bo'ladi.
    final pop = ((k - 0.85) / 0.15).clamp(0.0, 1.0);
    final end = points.last;
    canvas
      ..drawCircle(end, (dotRadius + ring) * pop, Paint()..color = ringColor)
      ..drawCircle(end, dotRadius * pop, Paint()..color = color);
  }

  @override
  bool shouldRepaint(SparklinePainter old) =>
      !listEquals(old.values, values) ||
      old.color != color ||
      old.mutedColor != mutedColor ||
      old.ringColor != ringColor ||
      old.strokeWidth != strokeWidth ||
      old.dotRadius != dotRadius ||
      old.progress != progress;
}
