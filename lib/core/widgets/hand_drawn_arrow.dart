import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

/// Qo'lda chizilgandek egri strelka (ko'rsatkichlar uchun, foydalanuvchi
/// talabi 2026-11-17: "animatsiya bo'lib chizilsin, tayyor rasm bo'lmasin").
///
/// [from] dan [to] ga yoysimon chiziq: kubik Bezye, ustiga qalam titrashidek
/// mayda to'lqin (uchlarida yo'qoladi — boshi va uchi aniq). [progress]
/// 0→[strokeEnd] — chiziq boshidan oxirigacha "chiziladi"; chiziq nishonga
/// yetgach ([strokeEnd]→1) uchidagi ikki qanot otilib chiqadi. Har ekranda
/// nishonga qarab o'zi quriladi (yo'l bir marta hisoblanadi va saqlanadi).
class HandDrawnArrowPainter extends CustomPainter {
  HandDrawnArrowPainter({
    required this.from,
    required this.to,
    required this.progress,
    required this.color,
    this.bend = 0.3,
    this.width = 3.2,
    this.leave,
    this.arrive,
  });

  final Offset from;
  final Offset to;
  final double progress;
  final Color color;

  /// Egrilik — chiziq uzunligiga nisbatan yon tomonga bo'rtish (ishorasi
  /// tomonni tanlaydi: musbat — yo'nalishga nisbatan chapga).
  final double bend;
  final double width;

  /// Chiqish va kirish yo'nalishlari (birlik vektor, masalan tepaga — (0, -1)):
  /// berilsa, chiziq [from] dan shu tomonga chiqadi va nishonga [arrive]
  /// tomonga qarab kiradi (uchi nishonga "tik" qaraydi); [bend] ishlatilmaydi.
  final Offset? leave;
  final Offset? arrive;

  /// Chiziq qanoti uzunligi (to'liq ochilganda).
  static const wing = 15.0;

  /// [progress] shu qiymatda chiziq to'liq chizilgan bo'ladi; keyin uchi ochiladi.
  static const strokeEnd = 0.82;

  /// Oxirgi hisoblangan yo'l (kirish animatsiyasida painter har kadrda yangidan
  /// yaratiladi, yo'l esa o'zgarmaydi).
  static (Object, PathMetric)? _cache;

  PathMetric? _metric() {
    final key = (from, to, bend, leave, arrive);
    final cached = _cache;
    if (cached != null && cached.$1 == key) return cached.$2;
    final metrics = _curve().computeMetrics().toList();
    if (metrics.isEmpty) return null;
    _cache = (key, metrics.first);
    return metrics.first;
  }

  Path _curve() {
    final d = to - from;
    final len = d.distance;
    if (len < 2) return Path();
    final normal = Offset(-d.dy, d.dx) / len;
    final reach = (len * 0.55).clamp(30.0, 150.0);
    final out1 = leave;
    final in2 = arrive;
    final c1 = out1 != null ? from + out1 * reach : from + d * 0.2 + normal * (len * bend);
    final c2 = in2 != null ? to - in2 * (reach * 0.8) : from + d * 0.8 + normal * (len * bend * 0.5);
    final base = Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, to.dx, to.dy);
    final metric = base.computeMetrics().first;
    final out = Path()..moveTo(from.dx, from.dy);
    const step = 3.0;
    for (var s = step; s < metric.length; s += step) {
      final t = metric.getTangentForOffset(s)!;
      final dir = t.vector / t.vector.distance;
      final side = Offset(-dir.dy, dir.dx);
      // Qalam titrashi: o'rtada eng ko'p, uchlarida nol.
      final fade = (1 - ((s / metric.length) - 0.5).abs() * 2).clamp(0.0, 1.0);
      final wobble = (math.sin(s / 21) * 0.9 + math.sin(s / 6.7) * 0.3) * fade;
      final p = t.position + side * wobble;
      out.lineTo(p.dx, p.dy);
    }
    out.lineTo(to.dx, to.dy);
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final m = _metric();
    if (m == null) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(m.extractPath(0, m.length * (progress / strokeEnd).clamp(0.0, 1.0)), paint);

    // Uchi: chiziq nishonga yetgandan keyin ikki qanot otilib chiqadi.
    final head = ((progress - strokeEnd) / (1 - strokeEnd)).clamp(0.0, 1.0);
    if (head <= 0) return;
    // Yo'nalish — oxirgi 14 pt bo'ylab (titrash uchiga ta'sir qilmasin).
    final end = m.getTangentForOffset(m.length)!.position;
    final back = m.getTangentForOffset(math.max(0, m.length - 14))!.position;
    var dir = end - back;
    if (dir.distance < 0.01) return;
    dir = dir / dir.distance;
    final w = wing * Curves.easeOutBack.transform(head);
    for (final a in const [0.5, -0.5]) {
      final r = Offset(-dir.dx, -dir.dy);
      final v = Offset(r.dx * math.cos(a) - r.dy * math.sin(a), r.dx * math.sin(a) + r.dy * math.cos(a));
      canvas.drawLine(end, end + v * w, paint);
    }
  }

  @override
  bool shouldRepaint(HandDrawnArrowPainter old) =>
      old.progress != progress ||
      old.from != from ||
      old.to != to ||
      old.color != color ||
      old.bend != bend ||
      old.width != width ||
      old.leave != leave ||
      old.arrive != arrive;
}
