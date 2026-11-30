import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Avatar atrofidagi halqalar (tasdiqlangan prototip `call_v1`).
enum RingStyle {
  /// Halqasiz (suhbat davom etmoqda, qo'ng'iroq tugagan).
  none,

  /// Kiruvchi qo'ng'iroq: avatar atrofida yumshoq to'lqinlar — jiringlash
  /// davomida uzluksiz (avvalgi 3 martadan keyin to'xtardi — ekran qotgandek).
  pulse,

  /// Chaqiruvchi: ingichka halqalar — gudok ritmida (1,1 s ovoz / 2,4 s jimlik).
  waves,

  /// Aloqa tiklanmoqda: uzuq-uzuq halqa, sekin buriladi.
  dashed,
}

/// Halqalar: [child] (avatar) markazda, halqalar uning atrofida ([avatar] —
/// avatar diametri; joy [box] ichida doim ajratilgan — holat almashganda ism
/// sakramaydi).
///
/// Harakat qismlarga bo'lingan: to'lqinlar chiqadi, keyin qisqa dam — dam
/// paytida kadr so'ralmaydi (qizish qoidasi). Ekran ko'rinmasa (ustida
/// sahifa — `TickerMode`) to'xtaydi. "Harakatni kamaytirish"da — bitta
/// harakatsiz kadr (prototipdagidek).
class RingPulse extends StatefulWidget {
  const RingPulse({super.key, required this.style, required this.avatar, required this.box, required this.child});

  final RingStyle style;
  final double avatar;
  final double box;
  final Widget child;

  /// Kiruvchi: to'lqinlar 2 s, dam 0,6 s.
  static const pulseActive = Duration(milliseconds: 2000);
  static const pulseRest = Duration(milliseconds: 600);

  /// Chaqiruvchi: gudok davri 3,5 s — to'lqinlar 1,8 s, dam 1,7 s.
  static const wavesActive = Duration(milliseconds: 1800);
  static const wavesRest = Duration(milliseconds: 1700);

  /// Qayta ulanish: halqa 1,4 s buriladi, 0,6 s dam.
  static const dashedActive = Duration(milliseconds: 1400);
  static const dashedRest = Duration(milliseconds: 600);

  @override
  State<RingPulse> createState() => _RingPulseState();
}

class _RingPulseState extends State<RingPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this)..addStatusListener(_onStatus);
  Timer? _rest;
  bool _reduce = false;
  bool _started = false;

  /// Dashed halqaning to'plangan burilishi (har davrda o'sadi — sakrashsiz).
  double _turn = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = reduceMotionOf(context);
    if (_started && reduce == _reduce) return;
    _started = true;
    _reduce = reduce;
    _restart();
  }

  @override
  void didUpdateWidget(RingPulse old) {
    super.didUpdateWidget(old);
    if (old.style != widget.style) _restart();
  }

  @override
  void dispose() {
    _rest?.cancel();
    _c.dispose();
    super.dispose();
  }

  (Duration, Duration)? get _timing => switch (widget.style) {
    RingStyle.none => null,
    RingStyle.pulse => (RingPulse.pulseActive, RingPulse.pulseRest),
    RingStyle.waves => (RingPulse.wavesActive, RingPulse.wavesRest),
    RingStyle.dashed => (RingPulse.dashedActive, RingPulse.dashedRest),
  };

  void _restart() {
    _rest?.cancel();
    _rest = null;
    _c.stop();
    _c.value = 0;
    final timing = _timing;
    if (timing == null || _reduce) return;
    _c.duration = timing.$1;
    unawaited(_c.forward(from: 0));
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted) return;
    final timing = _timing;
    if (timing == null || _reduce) return;
    if (widget.style == RingStyle.dashed) _turn += 1;
    // Dam: kadr yo'q (taymer — ko'rinmas ekranda ham arzon).
    _rest?.cancel();
    _rest = Timer(timing.$2, () {
      _rest = null;
      if (!mounted || _timing == null || _reduce) return;
      _c.value = 0;
      unawaited(_c.forward(from: 0));
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.box,
    child: CustomPaint(
      painter: _RingsPainter(
        style: widget.style,
        avatar: widget.avatar,
        progress: _c,
        still: _reduce,
        turn: () => _turn,
      ),
      child: Center(child: widget.child),
    ),
  );
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({
    required this.style,
    required this.avatar,
    required this.progress,
    required this.still,
    required this.turn,
  }) : super(repaint: progress);

  final RingStyle style;
  final double avatar;
  final Animation<double> progress;

  /// "Harakatni kamaytirish": prototipdagi bitta harakatsiz kadr.
  final bool still;
  final double Function() turn;

  static const _white = AppColors.callOnDark;

  /// Halqalarning eng katta radiusi (avatar radiusiga nisbatan): joy
  /// `box = avatar × 1,56`.
  static const _reach = 0.56;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = avatar / 2;
    switch (style) {
      case RingStyle.none:
        return;
      case RingStyle.pulse:
        if (still) {
          for (final (k, a) in const [(1.27, 0.14), (1.52, 0.06)]) {
            canvas.drawCircle(c, r * k, Paint()..color = _white.withValues(alpha: a));
          }
          return;
        }
        // Ikki to'lqin: ikkinchisi 0,5 s kechikib chiqadi.
        for (final start in const [0.0, 0.25]) {
          final p = ((progress.value - start) / 0.75).clamp(0.0, 1.0);
          if (p <= 0 || p >= 1) continue;
          final grow = Curves.easeOutCubic.transform(p);
          final fade = Curves.easeIn.transform(p);
          canvas.drawCircle(c, r * (1 + _reach * grow), Paint()..color = _white.withValues(alpha: 0.2 * (1 - fade)));
        }
      case RingStyle.waves:
        if (still) {
          for (final (k, a) in const [(1.17, 0.36), (1.35, 0.2), (1.53, 0.08)]) {
            canvas.drawCircle(c, r * k, _stroke(a));
          }
          return;
        }
        // Uch ingichka halqa ketma-ket tarqaladi (gudok boshida).
        for (final start in const [0.0, 0.15, 0.3]) {
          final p = ((progress.value - start) / 0.7).clamp(0.0, 1.0);
          if (p <= 0 || p >= 1) continue;
          final grow = Curves.easeOutCubic.transform(p);
          canvas.drawCircle(c, r * (1.05 + (_reach - 0.03) * grow), _stroke(0.42 * (1 - p)));
        }
      case RingStyle.dashed:
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = _white.withValues(alpha: 0.4);
        const n = 30;
        const step = 2 * math.pi / n;
        // Bir davrda uch uzuq qadamiga buriladi (dam paytida joyida qoladi;
        // butun qadam — keyingi davr sakrashsiz davom etadi).
        final spin = still ? 0.0 : (turn() + Curves.easeInOut.transform(progress.value)) * step * 3;
        final rr = r * 1.17;
        for (var i = 0; i < n; i++) {
          canvas.drawArc(Rect.fromCircle(center: c, radius: rr), spin + i * step, step * 0.42, false, paint);
        }
    }
  }

  static Paint _stroke(double alpha) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..color = _white.withValues(alpha: alpha);

  @override
  bool shouldRepaint(_RingsPainter old) => old.style != style || old.avatar != avatar || old.still != still;
}
