import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Xush kelibsiz sahifasining bezagi: markazda logo (splash'dan Hero bilan
/// keladi), atrofida ikki ingichka halqa va ular ustida ilova imkoniyatlari
/// belgilari — advokat, AI, hujjat, chat, adolat tarozisi (bir rangli,
/// fonsiz — "Xizmatlar" belgilari uslubida).
///
/// Paydo bo'lishi: halqalar chizilib boriladi, belgilar navbat bilan
/// "ochiladi", ortidagi yumshoq ko'k nur yonadi (≈1,5 s). Keyin halqalar
/// juda sekin qarama-qarshi tomonga aylanadi (90 s da bir marta) — past
/// chastotada ([spinStep], ≤ 20 kadr/s; 2026-11-21, unumdorlik: avval doim
/// 60/120 kadr/s chizilardi). Sahifa ustida boshqa sahifa yoki oyna (til
/// tanlash) ochilsa yoki ilova fonda bo'lsa to'xtaydi va qaytganda shu joyidan
/// davom etadi; "Harakatni kamaytirish"da (iOS va Android) hammasi darhol va
/// harakatsiz.
class WelcomeOrbit extends StatefulWidget {
  const WelcomeOrbit({super.key, required this.size, required this.center});

  /// Kvadrat tomoni.
  final double size;

  /// Markazdagi vidjet (logo).
  final Widget center;

  /// Halqalar radiusi (tomonning ulushi).
  static const outerRing = 0.455;
  static const innerRing = 0.295;

  /// Halqalarning bir aylanishi.
  static const spinPeriod = Duration(seconds: 90);

  /// Kirishdan keyin aylanish shu oraliqda yangilanadi (20 kadr/s): shunchalik
  /// sekin aylanishda qadam ko'zga ilinmaydi (tashqi halqada ≈ 0,6 pt).
  static const spinStep = Duration(milliseconds: 50);

  /// Belgilar: halqa (true — tashqi), boshlang'ich burchak (gradus, 0 —
  /// o'ngda, soat yo'nalishida).
  static const satellites = <(IconData, bool, double)>[
    (AppIcons.roleLawyer, true, 214),
    (AppIcons.ai, true, 326),
    (AppIcons.document, true, 98),
    (AppIcons.chat, false, 18),
    (AppIcons.scales, false, 162),
  ];

  @override
  State<WelcomeOrbit> createState() => _WelcomeOrbitState();
}

class _WelcomeOrbitState extends State<WelcomeOrbit> with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  /// Halqalarning aylanish burchagi (radian) — [WelcomeOrbit.spinStep] da bir yangilanadi.
  final _turn = ValueNotifier<double>(0);
  ValueListenable<TickerModeData>? _mode;
  late final AppLifecycleListener _life;
  Timer? _timer;
  bool _asked = false;
  bool _started = false;
  bool _reduce = false;
  bool _current = true;
  bool _foreground = true;

  /// Aylanish vaqti kadr vaqtlaridan (testlardagi soxta soatda ham to'g'ri):
  /// oldingi yurishlar yig'indisi, joriy yurishning birinchi va oxirgi kadri.
  Duration _spun = Duration.zero;
  Duration? _from;
  Duration? _last;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;
        _sync();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotionOf(context);
    // Ustida boshqa sahifa yoki oyna (til tanlash, kirish sahifasi) — aylanish to'xtaydi.
    _current = ModalRoute.isCurrentOf(context) ?? true;
    final mode = TickerMode.getValuesNotifier(context);
    if (!identical(mode, _mode)) {
      _mode?.removeListener(_sync);
      _mode = mode..addListener(_sync);
    }
    if (!_started) {
      _started = true;
      if (_reduce) {
        _enter.value = 1;
      } else {
        _enter.forward();
      }
    } else if (_reduce && !_enter.isCompleted) {
      _enter.value = 1;
    }
    _sync();
  }

  @override
  void dispose() {
    _stopSpin();
    _mode?.removeListener(_sync);
    _life.dispose();
    _enter.dispose();
    _turn.dispose();
    super.dispose();
  }

  bool get _spinning => mounted && !_reduce && (_mode?.value.enabled ?? true) && _current && _foreground;

  void _sync() => _spinning ? _startSpin() : _stopSpin();

  void _startSpin() {
    if (_timer != null) return;
    _timer = Timer.periodic(WelcomeOrbit.spinStep, (_) => _ask());
    _ask();
  }

  /// To'xtaydi; qaytganda shu burchakdan davom etadi.
  void _stopSpin() {
    _timer?.cancel();
    _timer = null;
    final from = _from;
    final last = _last;
    if (from != null && last != null) _spun += last - from;
    _from = null;
    _last = null;
  }

  /// Keyingi kadrda burchakni yangilaydi (kirish paytida o'sha kadrlarga qo'shiladi).
  void _ask() {
    if (_asked) return;
    _asked = true;
    SchedulerBinding.instance.scheduleFrameCallback(_onFrame);
  }

  void _onFrame(Duration now) {
    _asked = false;
    if (!mounted || _timer == null) return;
    final from = _from ??= now;
    _last = now;
    _turn.value = (_spun + (now - from)).inMicroseconds / WelcomeOrbit.spinPeriod.inMicroseconds * 2 * math.pi;
  }

  /// [t] ning [from]..[to] oralig'idagi ulushi (0..1), egri chiziq bilan.
  static double _phase(double t, double from, double to, Curve curve) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final s = widget.size;
    final glyph = (s * 0.112).clamp(26.0, 38.0);
    final glyphs = [for (final (icon, _, _) in WelcomeOrbit.satellites) IconTile(icon: icon, size: glyph)];
    final ring = Color.lerp(cs.outlineVariant, cs.primary, dark ? 0.42 : 0.2)!;
    // Bezak: belgilar ekran o'quvchiga o'qilmaydi (IconTile), logo — o'qiladi.
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: s,
        child: AnimatedBuilder(
          animation: Listenable.merge([_enter, _turn]),
          builder: (context, center) {
            final t = _enter.value;
            final turn = _turn.value;
            final angles = [
              for (final (_, outer, deg) in WelcomeOrbit.satellites) deg * math.pi / 180 + (outer ? turn : -turn),
            ];
            final shown = [
              for (var i = 0; i < glyphs.length; i++) _phase(t, 0.3 + i * 0.09, 0.68 + i * 0.09, Curves.easeOutBack),
            ];
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _OrbitPainter(
                      ringColor: ring,
                      glowColor: cs.primary,
                      dark: dark,
                      draw: _phase(t, 0, 0.58, Curves.easeInOutCubic),
                      glow: _phase(t, 0.05, 0.6, Curves.easeOut),
                      dots: _phase(t, 0.55, 0.95, Curves.easeOut),
                      turn: turn,
                      gaps: [
                        for (var i = 0; i < angles.length; i++)
                          if (shown[i] > 0.05) (WelcomeOrbit.satellites[i].$2, angles[i]),
                      ],
                      gapRadius: glyph * 0.62,
                    ),
                  ),
                ),
                for (var i = 0; i < glyphs.length; i++)
                  _place(
                    center: Offset(s / 2, s / 2),
                    radius: s * (WelcomeOrbit.satellites[i].$2 ? WelcomeOrbit.outerRing : WelcomeOrbit.innerRing),
                    angle: angles[i],
                    box: glyph,
                    shown: shown[i],
                    child: glyphs[i],
                  ),
                Center(child: center),
              ],
            );
          },
          child: widget.center,
        ),
      ),
    );
  }

  Widget _place({
    required Offset center,
    required double radius,
    required double angle,
    required double box,
    required double shown,
    required Widget child,
  }) {
    final p = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    return Positioned(
      left: p.dx - box / 2,
      top: p.dy - box / 2,
      width: box,
      height: box,
      child: Opacity(
        opacity: shown.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.4 + 0.6 * shown, child: child),
      ),
    );
  }
}

/// Halqalar (belgilar ostida uzilgan), ularning ustidagi mayda nuqtalar va
/// markazdagi yumshoq ko'k nur.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter({
    required this.ringColor,
    required this.glowColor,
    required this.dark,
    required this.draw,
    required this.glow,
    required this.dots,
    required this.turn,
    required this.gaps,
    required this.gapRadius,
  });

  final Color ringColor;
  final Color glowColor;
  final bool dark;

  /// Halqalar chizilgan qismi (0..1), nur va nuqtalar shaffofligi.
  final double draw;
  final double glow;
  final double dots;

  /// Aylanish burchagi (tashqi halqa soat yo'nalishida, ichki — teskari).
  final double turn;

  /// Belgilar: (tashqi halqadami, burchak) — halqa ularning ostida uzilgan.
  final List<(bool, double)> gaps;
  final double gapRadius;

  static const _outerDots = [62.0, 150.0, 268.0];
  static const _innerDots = [92.0, 250.0, 300.0];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.shortestSide;
    final outer = s * WelcomeOrbit.outerRing;
    final inner = s * WelcomeOrbit.innerRing;

    if (glow > 0) {
      final rect = Rect.fromCircle(center: c, radius: outer);
      final peak = (dark ? 0.26 : 0.14) * glow;
      canvas.drawCircle(
        c,
        outer,
        Paint()
          ..shader = RadialGradient(
            colors: [
              glowColor.withValues(alpha: peak),
              glowColor.withValues(alpha: peak * 0.45),
              glowColor.withValues(alpha: 0),
            ],
            stops: const [0, 0.42, 1],
          ).createShader(rect),
      );
    }

    if (draw > 0) {
      final paint = Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      // Tashqi halqa — tekis, ichki — punktir.
      _ring(canvas, c, outer, -math.pi / 2 + turn, draw, true, paint, dashed: false);
      _ring(canvas, c, inner, -math.pi / 2 - turn, draw, false, paint, dashed: true);
    }

    if (dots > 0) {
      final dot = Paint()..color = glowColor.withValues(alpha: (dark ? 0.75 : 0.55) * dots);
      for (final d in _outerDots) {
        final a = d * math.pi / 180 + turn;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * outer, 2.6, dot);
      }
      for (final d in _innerDots) {
        final a = d * math.pi / 180 - turn;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * inner, 2.2, dot);
      }
    }
  }

  /// [start] dan soat yo'nalishida [part] ulushigacha, belgilar ostini
  /// qoldirib chizadi.
  void _ring(
    Canvas canvas,
    Offset c,
    double r,
    double start,
    double part,
    bool outer,
    Paint paint, {
    required bool dashed,
  }) {
    const full = 2 * math.pi;
    final sweep = full * part;
    final half = math.asin((gapRadius / r).clamp(0.0, 1.0));
    // Uzilishlar [start] ga nisbatan [0, 2π) oralig'ida.
    final cuts = <(double, double)>[];
    for (final (onOuter, angle) in gaps) {
      if (onOuter != outer) continue;
      final m = _norm(angle - start);
      final a = m - half;
      final b = m + half;
      if (a < 0) {
        cuts
          ..add((a + full, full))
          ..add((0, b));
      } else if (b > full) {
        cuts
          ..add((a, full))
          ..add((0, b - full));
      } else {
        cuts.add((a, b));
      }
    }
    cuts.sort((x, y) => x.$1.compareTo(y.$1));
    final rect = Rect.fromCircle(center: c, radius: r);
    void arc(double from, double to) {
      if (to - from <= 0.001) return;
      if (!dashed) {
        canvas.drawArc(rect, start + from, to - from, false, paint);
        return;
      }
      final dash = 4 / r;
      final gap = 6 / r;
      for (var x = from; x < to; x += dash + gap) {
        canvas.drawArc(rect, start + x, math.min(dash, to - x), false, paint);
      }
    }

    var cursor = 0.0;
    for (final (a, b) in cuts) {
      if (a >= sweep) break;
      if (a > cursor) arc(cursor, a);
      cursor = math.max(cursor, b);
    }
    if (cursor < sweep) arc(cursor, sweep);
  }

  static double _norm(double a) {
    const full = 2 * math.pi;
    final x = a % full;
    return x < 0 ? x + full : x;
  }

  @override
  bool shouldRepaint(_OrbitPainter old) =>
      old.draw != draw ||
      old.glow != glow ||
      old.dots != dots ||
      old.turn != turn ||
      old.ringColor != ringColor ||
      old.dark != dark ||
      old.gaps.length != gaps.length ||
      old.gapRadius != gapRadius;
}
