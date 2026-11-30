import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/state_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/state_curves.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/state_pose.dart';

typedef _C = StateCurves;

/// Holat belgisi harakatining bezaklari: uchqunlar, tovush yoylari, "yozmoqda"
/// pufagi, "tayyor!" nurlari, yaltirash… Hammasi belgining o'z rangida (faqat
/// shaffofligi yoki oqroq ohangi farq qiladi) — bir rangli, rang-barang emas.
///
/// Chiziqlar "chizilib" paydo bo'ladi va "o'chib" ketadi (uzunligi o'sadi va
/// qisqaradi), shaffofligi deyarli o'zgarmaydi: qorong'i fonda yarim shaffof
/// ko'k "loyqa" dog' bo'lib qolmaydi.
///
/// Faqat faol qism ichida ko'rinadi: 0 va 1 da hammasi yo'q.
abstract final class StateAccents {
  /// Belgi ichidagilar (belgi bilan birga harakatlanadi; chizuvchi kanvas
  /// belgining o'zgartirish matritsasida): lupa oynasidagi yaltirash, karta
  /// va hujjat ustidan o'tuvchi yorug'lik.
  static void inside(Canvas canvas, StateGlyph glyph, double t, Rect box, Color ink) {
    switch (glyph.motion) {
      case StateMotion.search:
        final lens = glyph.shape?.lens(box);
        if (lens == null) return;
        // Qidirayotganda oyna biroz "shishadek" bo'yaladi, ustidan yaltirash o'tadi.
        final glass = 0.08 * _C.bell(t);
        if (glass > 0) canvas.drawOval(lens, Paint()..color = ink.withValues(alpha: glass));
        _glint(canvas, lens, ink, _C.seg(t, 0.06, 0.44));
        _glint(canvas, lens, ink, _C.seg(t, 0.56, 0.94));
      case StateMotion.float:
        _sheen(canvas, box, ink, _C.seg(t, 0.22, 0.86), 0.55);
      default:
        break;
    }
  }

  /// Atrofidagilar (belgi joyida). Belgi bilan kesishgan joyda belgi ingichka
  /// shaffof chiziq bilan o'yiladi — alohida shakllar "Xizmatlar" belgilaridagi
  /// kabi bir-biridan ajralib turadi. Chizuvchi qatlam (`saveLayer`) ichida.
  ///
  /// [matrix] — belgining shu lahzadagi o'zgartirishi: belgiga "yopishgan"
  /// bezaklar (quloqchin yonidagi tovush to'lqinlari) u bilan birga yuradi.
  static void around(
    Canvas canvas,
    StateGlyph glyph,
    double t,
    Size size,
    Rect box,
    StatePose pose,
    Color ink,
    Matrix4 matrix,
  ) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final h = box.width / 2;
    final w = s * 0.045;
    final gap = s * 0.028;
    switch (glyph.motion) {
      case StateMotion.ring:
        for (var k = 0; k < 2; k++) {
          final p = _C.seg(t, 0.06 + 0.18 * k, 0.56 + 0.18 * k);
          final r = h * (0.98 + 0.26 * k + 0.18 * _C.easeOut(p));
          final head = c.translate(0, -h * 0.2);
          for (final mid in [-0.2 * math.pi, -0.8 * math.pi]) {
            _stroke(canvas, _arc(head, r, mid, 0.22 * math.pi), ink, w, gap, _C.bell(p), 0.85);
          }
        }
      case StateMotion.typing:
        _typing(canvas, t, s, c - Offset(s / 2, s / 2), ink, gap);
      case StateMotion.twinkle:
        const spots = [(0.86, 0.15, 0.11), (0.11, 0.32, 0.078), (0.88, 0.8, 0.07)];
        final origin = c - Offset(s / 2, s / 2);
        for (var k = 0; k < spots.length; k++) {
          final (x, y, r) = spots[k];
          final p = _C.seg(t, 0.1 + 0.16 * k, 0.56 + 0.16 * k);
          final grow = _C.arch(p);
          if (grow <= 0) continue;
          _fill(canvas, _sparkle(origin + Offset(x * s, y * s), r * s * grow, 0.6 * p), ink, gap, 1);
        }
      case StateMotion.zap:
        final p = _C.seg(t, 0.16, 0.62);
        final e = math.pow(_C.arch(p), 0.7).toDouble();
        for (final ang in [-0.72 * math.pi, -0.1 * math.pi, 0.32 * math.pi]) {
          final dir = Offset(math.cos(ang), math.sin(ang));
          final r0 = h * (0.95 + 0.28 * p);
          _stroke(canvas, _ray(c, dir, r0, s * 0.1 * (1 - 0.5 * p)), ink, w, gap, e);
        }
      case StateMotion.listen:
        for (final (side, a, b) in [(-1.0, 0.04, 0.48), (1.0, 0.52, 0.96)]) {
          final p = _C.seg(t, a, b);
          if (p <= 0 || p >= 1) continue;
          // Quloq joyi belgi bilan birga egiladi — yoylar quloqchinni kesmaydi.
          final ear = MatrixUtils.transformPoint(matrix, c.translate(side * h * 0.62, h * 0.08));
          final mid = (side < 0 ? math.pi : 0.0) + pose.angle;
          for (var k = 0; k < 2; k++) {
            final q = _C.seg(p, 0.12 * k, 0.88 + 0.12 * k);
            final arc = _arc(ear, h * (0.5 + 0.24 * k + 0.08 * q), mid, 0.3 * math.pi);
            _stroke(canvas, arc, ink, w, gap, _C.bell(q), 0.85);
          }
        }
      case StateMotion.pop:
        burst(canvas, c, h, s, _C.seg(t, 0.08, 0.62), ink);
      case StateMotion.hop:
        // Qo'nishda oyoq ostida, ikki yonda kichik "chang" chiziqlari — qutiga
        // emas, belgining o'ziga tayanadi (oila, guruh rasmlari ostida bo'sh joy bor).
        final p = _C.seg(t, 0.6, 0.9);
        final e = _C.arch(p);
        if (e <= 0) return;
        final feet = glyph.inkIn(box);
        for (final side in [-1.0, 1.0]) {
          final from = Offset(feet.center.dx + side * feet.width / 2 * (0.98 + 0.22 * p), feet.bottom + s * 0.015);
          final dir = Offset(side * math.cos(0.14 * math.pi), -math.sin(0.14 * math.pi));
          _stroke(canvas, _ray(from, dir, 0, s * 0.07 * (1 - 0.5 * p)), ink, w * 0.8, gap, e, 0.8);
        }
      case StateMotion.buzz:
      case StateMotion.lock:
        final buzz = glyph.motion == StateMotion.buzz;
        final e = buzz ? _C.bell(t) : _C.bell(_C.seg(t, 0, 0.55));
        final strength = buzz ? 0.8 : 0.7;
        final centre = buzz ? c : c.translate(0, -h * 0.15);
        for (final mid in [0.0, math.pi]) {
          _stroke(canvas, _arc(centre, h * 1.08, mid, 0.13 * math.pi), ink, w * 0.85, gap, e, strength);
          _stroke(canvas, _arc(centre, h * 1.3, mid, 0.09 * math.pi), ink, w * 0.85, gap, e, strength * 0.7);
        }
      case StateMotion.send:
        final e = _C.bell(_C.seg(t, 0.04, 0.55));
        if (e <= 0) return;
        const dir = Offset(math.sqrt1_2, -math.sqrt1_2);
        const perp = Offset(math.sqrt1_2, math.sqrt1_2);
        final tail = c + Offset(pose.dx * s, pose.dy * s) + Offset(-h * 0.62, h * 0.62);
        for (var k = -1; k <= 1; k++) {
          final from = tail + perp * (k * s * 0.085) - dir * (k.abs() * s * 0.04);
          _stroke(canvas, _ray(from, -dir, 0, s * (k == 0 ? 0.14 : 0.09)), ink, w * 0.8, gap, e, 0.75);
        }
      default:
        break;
    }
  }

  /// "Tayyor!": belgi atrofida sakkizta qisqa nur tarqalib so'nadi ([p]
  /// 0..1; [h] — belgi yarim eni, [s] — joy o'lchami). Yopiq halqa emas — fon
  /// doirasidek ko'rinmasin. `SuccessBadge` ham shuni chizadi.
  static void burst(Canvas canvas, Offset c, double h, double s, double p, Color ink) {
    final e = _C.arch(p);
    if (e <= 0) return;
    final w = s * 0.045;
    final gap = s * 0.028;
    for (var k = 0; k < 8; k++) {
      final ang = math.pi * (k / 4 + 0.125);
      final long = k.isEven;
      final r0 = h * (1.24 + 0.26 * _C.easeOut(p));
      final len = s * (long ? 0.075 : 0.05) * (1 - 0.55 * p);
      _stroke(
        canvas,
        _ray(c, Offset(math.cos(ang), math.sin(ang)), r0, len),
        ink,
        w * (long ? 0.85 : 0.7),
        gap,
        e,
        0.9,
      );
    }
  }

  /// "Yozmoqda…" pufagidagi [i]-nuqtaning sakrashi (0..1): navbat bilan
  /// sakraydi, pufak yopilishidan oldin silliq to'xtaydi (bir kadrda sakramaydi).
  static double typingDot(double t, int i) {
    final k = (t - 0.28 - 0.07 * i) / 0.2;
    if (k <= 0) return 0;
    return _C.bell(k - k.floorToDouble()) * (1 - _C.seg(t, 0.7, 0.8));
  }

  /// "Yozmoqda…": belgining o'ng yuqorisida kichik pufak (bitta yaxlit shakl)
  /// o'sib chiqadi, ichidagi uch nuqta (o'yilgan teshik) navbat bilan sakraydi,
  /// so'ng pufak dumiga qarab kichrayib yo'qoladi (shaffofligi faqat oxirida).
  static void _typing(Canvas canvas, double t, double s, Offset origin, Color ink, double gap) {
    final grow = _C.backOut(_C.seg(t, 0.12, 0.28), 1.6) * (1 - _C.ease(_C.seg(t, 0.8, 0.97)));
    final a = _C.seg(t, 0.12, 0.135) * (1 - _C.seg(t, 0.9, 0.97));
    if (grow <= 0.01 || a <= 0) return;
    final centre = origin + Offset(s * 0.79, s * 0.18);
    final pill = Rect.fromCenter(center: centre, width: s * 0.36, height: s * 0.21);
    final anchor = pill.bottomLeft;
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.scale(grow, grow);
    canvas.translate(-anchor.dx, -anchor.dy);
    final body = Path.combine(
      PathOperation.union,
      Path()..addRRect(RRect.fromRectAndRadius(pill, Radius.circular(pill.height / 2))),
      Path()..addOval(Rect.fromCircle(center: pill.bottomLeft + Offset(s * 0.035, -s * 0.01), radius: s * 0.04)),
    );
    _fill(canvas, body, ink, gap, a);
    final cut = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Color.fromRGBO(0, 0, 0, a);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(centre + Offset((i - 1) * s * 0.085, -s * 0.032 * typingDot(t, i)), s * 0.027, cut);
    }
    canvas.restore();
  }

  /// Lupa oynasi bo'ylab qiya, yumshoq yaltirash tasmasi ([u] 0..1 —
  /// yuqori-chapdan pastki-o'ngga).
  static void _glint(Canvas canvas, Rect lens, Color ink, double u) {
    final a = 0.5 * _C.bell(u);
    if (a <= 0) return;
    const n = Offset(math.sqrt1_2, math.sqrt1_2);
    final d = lens.width;
    final p = lens.center + n * (d * (-0.75 + 1.5 * _C.ease(u)));
    final band = d * 0.2;
    canvas.save();
    canvas.clipPath(Path()..addOval(lens));
    canvas.drawRect(
      lens,
      Paint()
        ..shader = ui.Gradient.linear(
          p - n * band,
          p + n * band,
          [ink.withValues(alpha: 0), ink.withValues(alpha: a), ink.withValues(alpha: 0)],
          const [0, 0.5, 1],
        ),
    );
    canvas.restore();
  }

  /// Belgi ustidan o'tuvchi oqish yorug'lik tasmasi (faqat belgi shakli ustida).
  static void _sheen(Canvas canvas, Rect box, Color ink, double u, double strength) {
    final a = strength * _C.bell(u);
    if (a <= 0) return;
    final light = Color.lerp(ink, Colors.white, 0.62)!;
    final x = box.left + box.width * (-0.45 + 1.9 * u);
    final band = box.width * 0.24;
    final shader = ui.Gradient.linear(
      Offset(x - band, box.top + box.height * 0.1),
      Offset(x + band, box.top - box.height * 0.1),
      [light.withValues(alpha: 0), light.withValues(alpha: a), light.withValues(alpha: 0)],
      const [0, 0.5, 1],
    );
    canvas.drawRect(
      box.inflate(box.width * 0.2),
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.srcATop,
    );
  }

  /// To'rt qirrali uchqun (yulduzcha), [turn] — burilish (radian).
  static Path _sparkle(Offset c, double r, double turn) {
    final w = r * 0.24;
    final path = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(w, -w, r, 0)
      ..quadraticBezierTo(w, w, 0, r)
      ..quadraticBezierTo(-w, w, -r, 0)
      ..quadraticBezierTo(-w, -w, 0, -r)
      ..close();
    final m = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..rotateZ(turn);
    return path.transform(m.storage);
  }

  /// [centre] atrofida [mid] yo'nalishda, [sweep] kenglikdagi yoy.
  static Path _arc(Offset centre, double r, double mid, double sweep) =>
      Path()..addArc(Rect.fromCircle(center: centre, radius: r), mid - sweep / 2, sweep);

  /// [from] dan [dir] yo'nalishda: [r0] masofadan boshlanib, [len] uzunlikdagi chiziq.
  static Path _ray(Offset from, Offset dir, double r0, double len) => Path()
    ..moveTo(from.dx + dir.dx * r0, from.dy + dir.dy * r0)
    ..lineTo(from.dx + dir.dx * (r0 + len), from.dy + dir.dy * (r0 + len));

  /// [path] ning o'rtasidagi [k] ulushi (0..1).
  static Path _middle(Path path, double k) {
    final out = Path();
    for (final m in path.computeMetrics()) {
      final cut = m.length * (1 - k) / 2;
      if (m.length - 2 * cut <= 0) continue;
      out.addPath(m.extractPath(cut, m.length - cut), Offset.zero);
    }
    return out;
  }

  /// Yumaloq uchli chiziq; ostidagi belgi chiziq atrofida [gap] qadar o'yiladi.
  ///
  /// [env] (0..1) — shu lahzadagi "borligi": chiziq o'rtasidan o'sib chiqadi va
  /// qisqarib yo'qoladi; shaffofligi faqat eng qisqa paytida pasayadi, aks
  /// holda [strength] (qorong'i fonda loyqa yarim shaffof dog' qolmasin).
  static void _stroke(
    Canvas canvas,
    Path path,
    Color ink,
    double width,
    double gap,
    double env, [
    double strength = 1,
  ]) {
    final e = env.clamp(0.0, 1.0);
    if (e <= 0 || strength <= 0) return;
    final k = _C.ease(math.min(1.0, e / 0.7));
    final a = (strength * math.min(1.0, e / 0.15)).clamp(0.0, 1.0);
    final shown = k >= 0.999 ? path : _middle(path, k);
    final wk = width * (0.65 + 0.35 * k);
    canvas.drawPath(
      shown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wk + 2 * gap
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, a),
    );
    canvas.drawPath(
      shown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wk
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = ink.withValues(alpha: a),
    );
  }

  /// To'ldirilgan shakl; ostidagi belgi shakl atrofida [gap] qadar o'yiladi.
  static void _fill(Canvas canvas, Path path, Color ink, double gap, double alpha) {
    if (alpha <= 0) return;
    final a = alpha.clamp(0.0, 1.0);
    final cut = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Color.fromRGBO(0, 0, 0, a);
    canvas.drawPath(path, cut);
    canvas.drawPath(
      path,
      cut
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * gap
        ..strokeJoin = StrokeJoin.round,
    );
    // Shakl va uchlarini yumaloqlovchi ingichka chiziq — bitta qatlamda:
    // yarim shaffof paytda chetida to'qroq hoshiya qolmaydi.
    if (a < 1) canvas.saveLayer(path.getBounds().inflate(gap), Paint()..color = Color.fromRGBO(0, 0, 0, a));
    canvas.drawPath(path, Paint()..color = ink);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = gap * 0.35
        ..strokeJoin = StrokeJoin.round,
    );
    if (a < 1) canvas.restore();
  }
}
