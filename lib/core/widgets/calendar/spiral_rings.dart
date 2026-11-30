import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_palette.dart';

/// Stol kalendarining metall spiral halqalari (namuna `design/references/
/// image copy 53.png`): har biri — varaqning yuqori chetidan ko'tarilib,
/// varaqdagi teshikka kirib ketadigan qo'sh sim. Sim — kumushrang gradient
/// (yorug' o'rta, qorong'i chetlar) va yengil yaltirash; varaq ustida —
/// halqa soyasi; teshik — to'q, ichida simning pastki qismi ko'rinadi.
///
/// Varaqlar ustida chiziladi va varaq almashganda JOYIDA qoladi (ilmoq).
/// Faqat chiziladi — kadr so'ramaydi.
class SpiralRingsPainter extends CustomPainter {
  const SpiralRingsPainter({required this.top});

  /// Varaq yuqori cheti (bo'yalgan maydon ichida).
  final double top;

  /// Teshik markazi varaq chetidan shuncha pastda.
  static const holeY = 13.0;
  static const _holeW = 10.0;
  static const _holeH = 16.0;

  /// Halqalar soni ([width] bo'yicha) — 6 dan 11 gacha.
  static int countFor(double width) => ((width - 56) / 34).floor().clamp(6, 11);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final n = countFor(w);
    final left = w * 0.1;
    final step = n > 1 ? (w - 2 * left) / (n - 1) : 0.0;
    for (var i = 0; i < n; i++) {
      _ring(canvas, left + step * i);
    }
  }

  void _ring(Canvas canvas, double x) {
    final hole = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, top + holeY), width: _holeW, height: _holeH),
      const Radius.circular(_holeW / 2),
    );
    // Varaq ustidagi soya (halqa varaqqa tegib turgan joyda).
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(x - 20, top, x + 20, top + 30))
      ..drawOval(
        Rect.fromCenter(center: Offset(x + 1.5, top + 4), width: 16, height: 7),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6),
      )
      ..restore();
    // Teshik: to'q, yuqori chetida ingichka yorug'lik.
    canvas
      ..drawRRect(
        hole,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NotebookPalette.holeTop, NotebookPalette.holeBottom],
          ).createShader(hole.outerRect),
      )
      ..drawRRect(
        hole.deflate(0.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.10),
      );
    // Qo'sh sim: varaq ustida (yuqori chetidan yuqori) va teshik ichida ko'rinadi.
    for (final dx in const [-3.1, 3.1]) {
      final wire = RRect.fromLTRBR(
        x + dx - 3.4,
        1,
        x + dx + 3.4,
        top + holeY + _holeH / 2 - 2,
        const Radius.circular(3.4),
      );
      final metal = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..shader = const LinearGradient(
          colors: NotebookPalette.metal,
          stops: NotebookPalette.metalStops,
        ).createShader(wire.outerRect);
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(x - 20, -4, x + 20, top))
        ..drawRRect(wire, metal)
        // Yaltirash — simning tepa yoyida.
        ..drawArc(
          Rect.fromLTWH(wire.left + 0.6, wire.top + 0.4, wire.width - 1.2, 6),
          math.pi * 1.1,
          math.pi * 0.5,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = Colors.white.withValues(alpha: 0.85),
        )
        ..restore()
        ..save()
        ..clipRRect(hole)
        ..drawRRect(wire, metal)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(SpiralRingsPainter old) => old.top != top;
}
