import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Yumaloq to'rtburchak (kapsula) chegarasi bo'ylab yuguruvchi yorug'lik — bosh
/// sahifadagi AI maydoni va AI sahifasidagi savol maydoni uchun umumiy.
/// Bosh qismi yorqin (o'zagi oqish),
/// ortida so'nib boruvchi dum, ostida xira nur. Har aylanish boshida va
/// oxirida yumshoq paydo bo'ladi va so'nadi.
///
/// Nur (2026-11-21, unumdorlik — telefon qizimasin): avval har kadrda 6 ta
/// `MaskFilter.blur` li chiziq edi (har biri alohida xiralashtirish o'tishi).
/// Endi bir marta chizilgan yumshoq Gauss dog'i chegara bo'ylab teng oraliqda
/// bitta `drawRawAtlas` bilan qo'yiladi — ko'rinishi avvalgidek: ko'ndalang
/// kesimi (6 pt chiziq ⊗ blur σ 5 ≈ Gauss σ 5,3 pt, markazida 0,451), dum
/// bo'ylab 6 pog'onali so'nish (0,45·(i/6)²) va rangi o'zgarmagan.
class RunningLightPainter extends CustomPainter {
  RunningLightPainter({required this.progress, required this.color, required this.core, required this.radius})
    : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final Color core;
  final double radius;

  /// Dum uzunligi — chegara uzunligiga nisbatan.
  static const tail = 0.32;
  static const _slices = 20;

  /// Nur pog'onalari: dumdan boshga qarab i-pog'ona shaffofligi `0,45·(i/6)²`.
  static const _glowSteps = 6;
  static const _glowAlpha = 0.45;

  /// Nurning ko'ndalang kesimi — avvalgi 6 pt chiziq + `MaskFilter.blur(σ 5)`:
  /// Gauss σ = √(5² + 6²/12), markaz chizig'ida chiziq rangining
  /// erf(3 / (5·√2)) ≈ 0,451 qismi.
  static final _sigma = math.sqrt(25 + 36 / 12);
  static const _peak = 0.451;

  /// Dog'lar orasidagi masofa (pt, ≈1,5·σ): yig'indisi baribir tekis
  /// (to'lqini 0,04 % dan kam), bitta dum uchun ~30 ta dog'.
  static const _spacing = 8.0;

  /// Dog' rasmi (px): markazdan chetigacha 3σ (3x ekranda ~1:1).
  static const _spritePx = 96;
  static ui.Image? _sprite;
  static final _atlasPaint = Paint()..filterQuality = FilterQuality.low;

  /// Dog' profili: `u` — markazdan masofa (chetigacha 1 = 3σ); Gauss, chetida aynan 0.
  static final _edge = math.exp(-4.5);
  static double _profile(double u) => u >= 1 ? 0 : (math.exp(-4.5 * u * u) - _edge) / (1 - _edge);

  /// Bir to'g'ri chiziq bo'ylab profil yig'indisi, σ birligida (∫p dr / σ):
  /// teng oraliqli dog'lar markaz chizig'ida shuncha·σ/oraliq beradi.
  static final _mass = () {
    const n = 600;
    var s = 0.0;
    for (var i = -n; i <= n; i++) {
      s += _profile((i / n).abs());
    }
    return s * 3 / n;
  }();

  Size? _size;
  ui.PathMetric? _metric;

  /// Chegara bo'ylab teng oraliqdagi nuqtalar (x, y) — dog'larni qo'yish uchun.
  Float32List? _points;
  double _pointStep = 1;
  Float32List? _rst;
  Float32List? _rects;
  Int32List? _colors;

  /// Chegara chizig'i (o'lcham o'zgarmasa qayta hisoblanmaydi).
  ui.PathMetric _metricFor(Size size) {
    final cached = _metric;
    if (cached != null && _size == size) return cached;
    final rect = (Offset.zero & size).deflate(0.5);
    final r = math.min(radius, rect.shortestSide / 2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
    _size = size;
    _points = null;
    return _metric = path.computeMetrics().first;
  }

  /// Chegaradagi nuqtalar jadvali (~1 pt oraliqda; oxirgisi — boshidagi nuqta).
  Float32List _pointsFor(ui.PathMetric m) {
    final cached = _points;
    if (cached != null) return cached;
    final len = m.length;
    final n = math.max(2, len.ceil() + 1);
    final step = len / (n - 1);
    final pts = Float32List(n * 2);
    for (var i = 0; i < n; i++) {
      final p = m.getTangentForOffset(math.min(i * step, len))?.position ?? Offset.zero;
      pts[i * 2] = p.dx;
      pts[i * 2 + 1] = p.dy;
    }
    _pointStep = step;
    return _points = pts;
  }

  static ui.Image _glowSprite() => _sprite ??= _makeSprite();

  /// Oq yumshoq dog' (rangini har dog' beradi — `modulate`).
  static ui.Image _makeSprite() {
    const s = _spritePx;
    const c = Offset(s / 2, s / 2);
    final stops = [for (var i = 0; i <= 32; i++) i / 32];
    final colors = [for (final u in stops) const Color(0xFFFFFFFF).withValues(alpha: _profile(u))];
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawCircle(c, s / 2, Paint()..shader = ui.Gradient.radial(c, s / 2, colors, stops));
    return recorder.endRecording().toImageSync(s, s);
  }

  /// Yopiq chiziqdan [from]..[to] bo'lagi (boshidan o'tib ketsa — ikki bo'lak).
  static Path _segment(ui.PathMetric m, double from, double to) {
    final len = m.length;
    final a = from % len;
    final b = to % len;
    if (b >= a) return m.extractPath(a, b);
    return m.extractPath(a, len)..addPath(m.extractPath(0, b), Offset.zero);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1 || size.isEmpty) return;
    // Aylanish boshi va oxirida yumshoq paydo bo'lish / so'nish.
    final fade = math.min(1.0, math.min(t / 0.12, (1 - t) / 0.12));
    if (fade <= 0) return;
    final m = _metricFor(size);
    final len = m.length;
    final head = t * len;
    final tailLen = len * tail;
    // Nur: dum bo'ylab yumshoq dog'lar (bitta chizish).
    _paintGlow(canvas, m, head, tailLen, fade);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    // Chiziq: dumdan boshga qarab yorqinlashadi.
    for (var i = 0; i < _slices; i++) {
      final a = i / _slices;
      final b = (i + 1) / _slices;
      final seg = _segment(m, head - tailLen * (1 - a), head - tailLen * (1 - b));
      canvas.drawPath(seg, line..color = color.withValues(alpha: b * b * fade));
    }
    // Bosh: yaltiroq oqish o'zak.
    final tip = _segment(m, head - tailLen * 0.08, head);
    canvas.drawPath(
      tip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = core.withValues(alpha: fade),
    );
  }

  /// Dumning [tailLen] uzunligi bo'ylab teng oraliqda Gauss dog'lari:
  /// i-pog'onadagi dog'lar shu pog'ona shaffofligida. Ustma-ust qo'yilganda
  /// (`srcOver`) markaz chizig'i aynan avvalgi xira chiziqdek bo'lsin:
  /// `1 − Π(1 − a·gₖ) ≈ 1 − e^(−a·G) = maqsad` → `a = −ln(1 − maqsad) / G`.
  void _paintGlow(Canvas canvas, ui.PathMetric m, double head, double tailLen, double fade) {
    final pts = _pointsFor(m);
    final len = m.length;
    final count = math.max(1, (tailLen / _spacing).round());
    final step = tailLen / count;
    var rst = _rst;
    var rects = _rects;
    var colors = _colors;
    if (rst == null || rects == null || colors == null || colors.length != count) {
      _rst = rst = Float32List(count * 4);
      _rects = rects = Float32List(count * 4);
      _colors = colors = Int32List(count);
      for (var k = 0; k < count; k++) {
        rects[k * 4 + 2] = _spritePx.toDouble();
        rects[k * 4 + 3] = _spritePx.toDouble();
      }
    }
    final sigma = _sigma;
    final mass = _mass * sigma / step;
    final scale = 6 * sigma / _spritePx;
    final half = 3 * sigma;
    final last = pts.length ~/ 2 - 1;
    final start = head - tailLen;
    for (var k = 0; k < count; k++) {
      // Dog' — o'z oralig'ining o'rtasida (dum ikki uchida ham aynan tugaydi).
      final u = (k + 0.5) / count;
      final level = (u * _glowSteps).ceil().clamp(1, _glowSteps) / _glowSteps;
      final target = _peak * _glowAlpha * level * level * fade;
      final a = -math.log(1 - target) / mass;
      // Chegaradagi joyi — jadvaldan (chiziqli oraliq qiymat).
      var s = (start + u * tailLen) % len;
      if (s < 0) s += len;
      final f = s / _pointStep;
      var i = f.floor();
      if (i >= last) i = last - 1;
      final w = (f - i).clamp(0.0, 1.0);
      final x = pts[i * 2] + (pts[i * 2 + 2] - pts[i * 2]) * w;
      final y = pts[i * 2 + 1] + (pts[i * 2 + 3] - pts[i * 2 + 1]) * w;
      final j = k * 4;
      rst[j] = scale;
      rst[j + 1] = 0;
      rst[j + 2] = x - half;
      rst[j + 3] = y - half;
      colors[k] = color.withValues(alpha: a.clamp(0.0, 1.0)).toARGB32();
    }
    canvas.drawRawAtlas(_glowSprite(), rst, rects, colors, BlendMode.modulate, null, _atlasPaint);
  }

  @override
  bool shouldRepaint(RunningLightPainter old) =>
      old.color != color || old.core != core || old.radius != radius || old.progress != progress;
}
