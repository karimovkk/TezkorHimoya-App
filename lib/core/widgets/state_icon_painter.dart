import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/state_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/state_accents.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/state_pose.dart';

/// Holat belgisini chizadi (`IconBadge` ichida): fonsiz qalin belgi, harakat
/// holati ([StateGlyph.motion] → [StatePose]) va bezaklari — hammasi bitta
/// qatlamda (bezak belgi bilan kesishsa, belgi o'yiladi).
///
/// Kadr sayin vidjet qayta qurilmaydi: [intro], [active] va [turns]
/// o'zgarganda faqat qayta chiziladi.
class StateIconPainter extends CustomPainter {
  StateIconPainter({
    required this.glyph,
    required this.color,
    required this.intro,
    required this.active,
    required this.turns,
    this.image,
    this.still = false,
    this.fraction = 0.7,
  }) : super(repaint: Listenable.merge([intro, active, turns]));

  /// Shundan kichik joyda (ro'yxat qatorlaridagi 46–48 pt) siljish va
  /// burilish kattaroq — harakat sezilsin ("qimirlamayapti" demasin).
  static const smallSlot = 64.0;
  static const _maxAmp = 1.4;

  final StateGlyph glyph;

  /// Belgi rangi (bezaklar ham shu rangda).
  final Color color;

  /// Paydo bo'lish (0..1): kattalashib, tiniqlashib chiqadi.
  final Animation<double> intro;

  /// Faol qism ichidagi vaqt (0..1).
  final Animation<double> active;

  /// Necha marta to'liq aylangani ([StateMotion.carriesOver]): qum soat toq
  /// bo'lsa 180° da, soat millari shuncha aylanish oldinda.
  final ValueListenable<int> turns;

  /// Yuklangan rasm ([StateGlyph.asset]); hali yo'q bo'lsa — chizilmaydi.
  final ui.Image? image;

  /// Tinch: harakat va bezaksiz ("Harakatni kamaytirish", `animate: false`).
  final bool still;

  /// Belgi joyning qancha qismini egallaydi (qolgani — bezaklar uchun).
  final double fraction;

  /// [s] o'lchamli joyda harakat kuchaytirgichi.
  static double amplitude(double s) => s < smallSlot ? math.min(_maxAmp, smallSlot / s) : 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (s <= 0) return;
    final motion = glyph.motion;
    final t = still ? 0.0 : active.value;
    final pose = still
        ? StatePose.rest
        : motion.pose(t).adjusted(amp: amplitude(s), spin: glyph.spin, keepAngle: motion.halfTurn);
    final p = still ? 1.0 : intro.value.clamp(0.0, 1.0);
    final grow = 0.6 + 0.4 * Curves.easeOutBack.transform(p);
    final alpha = color.a * Curves.easeOut.transform((p / 0.4).clamp(0.0, 1.0)) * pose.opacity.clamp(0.0, 1.0);
    if (alpha <= 0) return;

    final ink = color.withValues(alpha: 1);
    final centre = size.center(Offset.zero);
    final side = s * fraction * glyph.boost;
    final box = Rect.fromCenter(center: centre, width: side, height: side);
    // Soat millari: oldingi aylanishlarda yurgani + shu aylanishdagi "chiq"lar.
    final hands = motion == StateMotion.tick ? 2.0 * turns.value + (still ? 0 : motion.ticks(t)) : 0.0;
    final m = _matrix(pose, box, centre, s, grow);

    canvas.saveLayer((Offset.zero & size).inflate(s * 0.3), Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    canvas.save();
    canvas.transform(m.storage);
    _paintGlyph(canvas, box, ink, hands, motion == StateMotion.offline ? t : 0);
    if (!still) StateAccents.inside(canvas, glyph, t, box, ink);
    canvas.restore();
    if (!still) StateAccents.around(canvas, glyph, t, size, box, pose, ink, m);
    canvas.restore();
  }

  /// Siljish → paydo bo'lish kattaligi (markaz atrofida) → tayanch nuqta
  /// atrofida 3D qiyshayish, burilish va cho'zilish.
  Matrix4 _matrix(StatePose pose, Rect box, Offset centre, double s, double grow) {
    final origin = glyph.origin;
    final pivot = Offset(box.left + origin.dx * box.width, box.top + origin.dy * box.height);
    final m = Matrix4.identity()..translateByDouble(pose.dx * s, pose.dy * s, 0, 1);
    if (grow != 1) {
      m
        ..translateByDouble(centre.dx, centre.dy, 0, 1)
        ..scaleByDouble(grow, grow, 1, 1)
        ..translateByDouble(-centre.dx, -centre.dy, 0, 1);
    }
    m.translateByDouble(pivot.dx, pivot.dy, 0, 1);
    if (pose.tiltX != 0 || pose.tiltY != 0) {
      // Yaqinlik (perspektiva): belgi o'lchamiga nisbatan — kichik belgida ham 3D sezilsin.
      m.multiply(Matrix4.identity()..setEntry(3, 2, glyph.motion.depth / box.width));
      if (pose.tiltX != 0) {
        m
          ..rotateZ(glyph.axis)
          ..rotateX(pose.tiltX)
          ..rotateZ(-glyph.axis);
      }
      if (pose.tiltY != 0) m.rotateY(pose.tiltY);
    }
    final half = glyph.motion.halfTurn ? math.pi * (turns.value % 2) : 0.0;
    m
      ..rotateZ(pose.angle + half)
      ..scaleByDouble(pose.scaleX, pose.scaleY, 1, 1)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
    return m;
  }

  void _paintGlyph(Canvas canvas, Rect box, Color ink, double hands, double phase) {
    final shape = glyph.shape;
    if (shape != null) return shape.paint(canvas, box, ink, hands: hands, phase: phase);
    final img = image;
    if (img != null) {
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      final fit = applyBoxFit(BoxFit.contain, src.size, box.size);
      final dst = Alignment.center.inscribe(fit.destination, box);
      canvas.drawImageRect(
        img,
        src,
        dst,
        Paint()
          ..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn)
          ..filterQuality = FilterQuality.medium
          ..isAntiAlias = true,
      );
      return;
    }
    final icon = glyph.icon;
    if (icon == null) return;
    // Zaxira (Phosphor Fill): kamdan-kam (trubka, ID karta) — har chizishda
    // yangi matn chizgichi, keshlanmaydi (bo'shatish oson).
    final text = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: box.width,
          height: 1,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, box.center - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(StateIconPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.image != image ||
      old.still != still ||
      old.fraction != fraction ||
      old.intro != intro ||
      old.active != active ||
      old.turns != turns;
}
