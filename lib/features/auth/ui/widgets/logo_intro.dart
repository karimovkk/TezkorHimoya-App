import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';

/// Kirish animatsiyasi: logoning 4 bo'lagi har tomondan kelib qalqonni
/// yig'adi, logo bir marta "nafas oladi" va ostida "Tezkor Himoya" yozuvi
/// paydo bo'ladi. Boshlanishida telefon bir marta tebranadi.
///
/// Bo'laklar rasmiy `design/logo/logo-icon.png` dan kesilgan (`assets/images/logo/intro/`),
/// joylari belgi chegarasiga nisbatan ulushda — yig'ilgan oxirgi kadr
/// ilova belgisi bilan aynan bir xil.
///
/// Tizimda "harakatni kamaytirish" yoqilgan bo'lsa, animatsiyasiz darhol
/// tayyor logo ko'rsatiladi.
class LogoIntro extends StatefulWidget {
  const LogoIntro({super.key, required this.onFinished, this.logoHeight = 132});

  /// Animatsiya tugaganda (bir marta).
  final VoidCallback onFinished;

  /// Qalqon balandligi.
  final double logoHeight;

  static const duration = Duration(milliseconds: 1900);

  @override
  State<LogoIntro> createState() => _LogoIntroState();
}

/// Belgi chegarasi eni/bo'yi (manba: 844 x 940 px).
const double _markAspect = 844 / 940;

/// "Tezkor Himoya" yozuvi eni/bo'yi (849 x 133 px).
const double _wordmarkAspect = 849 / 133;

class _Piece {
  const _Piece(
    this.asset,
    this.left,
    this.top,
    this.width,
    this.height, {
    required this.start,
    required this.end,
    this.dx = 0,
    this.dy = 0,
    this.turns = 0,
    this.fromScale = 1,
    this.curve = Curves.easeOutCubic,
  });

  final String asset;

  /// Belgi chegarasiga nisbatan joy (0..1).
  final double left, top, width, height;

  /// Animatsiyaning qaysi qismida harakatlanadi (0..1).
  final double start, end;

  /// Boshlang'ich siljish (belgi o'lchamiga nisbatan), burilish (aylanish ulushi), masshtab.
  final double dx, dy, turns, fromScale;
  final Curve curve;
}

const _pieces = [
  // Qalqon tepasi — yuqoridan tushadi.
  _Piece('shield_top', -0.00592, -0.00532, 1.01066, 0.68191, start: 0.00, end: 0.30, dy: -0.55, fromScale: 0.92),
  // Pastki o'roq — pastdan aylanib keladi.
  _Piece('shield_bottom', 0.03436, 0.46277, 0.81398, 0.54149, start: 0.08, end: 0.38, dy: 0.55, turns: -0.035),
  // "T" — yuqoridan tushib, ozgina "sakraydi".
  _Piece('letter_t', 0.15521, 0.22872, 0.61967, 0.59043, start: 0.24, end: 0.52, dy: -0.40, curve: Curves.easeOutBack),
  // "H" — o'ngdan kirib keladi.
  _Piece('letter_h', 0.49171, 0.38617, 0.37796, 0.48404, start: 0.34, end: 0.62, dx: 0.50, curve: Curves.easeOutBack),
];

class _LogoIntroState extends State<LogoIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: LogoIntro.duration);
  bool _started = false;
  bool _finished = false;

  /// Yig'ilgandan keyin bir marta "nafas olish": 1 → 1.06 → 1.
  late final Animation<double> _pulse = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.06).chain(CurveTween(curve: Curves.easeOut)), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 1),
  ]).animate(CurvedAnimation(parent: _c, curve: const Interval(0.62, 0.80)));

  late final Animation<double> _word = CurvedAnimation(parent: _c, curve: const Interval(0.66, 0.88, curve: Curves.easeOutCubic));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  Future<void> _start() async {
    // Bo'laklar oldindan yuklanadi — birinchi kadrda "miltillash" bo'lmasin.
    // Ko'pi bilan 300 ms kutiladi: animatsiya hech qachon osilib qolmaydi.
    await Future.any([
      Future.wait([
        for (final p in _pieces) precacheImage(AssetImage('assets/images/logo/intro/${p.asset}.png'), context),
        precacheImage(const AssetImage('assets/images/logo/intro/wordmark.png'), context),
      ]),
      Future<void>.delayed(const Duration(milliseconds: 300)),
    ]);
    if (!mounted) return;
    // Animatsiya boshlanishi bilan bir marta tebranish (iOS Taptic / Android
    // vibratsiya). Kutilmaydi — tebranish animatsiyani hech qachon to'xtatmasin.
    unawaited(HapticFeedback.mediumImpact());
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      _finish();
      return;
    }
    await _c.forward().orCancel.catchError((_) {});
    _finish();
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.logoHeight;
    final w = h * _markAspect;
    final wordHeight = h * 0.21;
    return Semantics(
      label: AppLocalizations.of(context).commonAppName,
      image: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: _pulse.value,
                // Animatsiyadan keyin logo kirish sahifasiga "uchib" o'tadi.
                child: Hero(
                  tag: BrandHero.mark,
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [for (final p in _pieces) _piece(p, w, h)],
                    ),
                  ),
                ),
              ),
              SizedBox(height: h * 0.2),
              Opacity(
                opacity: _word.value,
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - _word.value)),
                  child: Hero(
                    tag: BrandHero.wordmark,
                    child: Image.asset(
                      'assets/images/logo/intro/wordmark.png',
                      height: wordHeight,
                      width: wordHeight * _wordmarkAspect,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _piece(_Piece p, double w, double h) {
    final raw = ((_c.value - p.start) / (p.end - p.start)).clamp(0.0, 1.0);
    final v = p.curve.transform(raw); // easeOutBack 1 dan ozgina oshadi — "sakrash"
    final rest = 1 - v;
    final opacity = Curves.easeOut.transform((raw * 1.6).clamp(0.0, 1.0));
    return Positioned(
      left: p.left * w,
      top: p.top * h,
      width: p.width * w,
      height: p.height * h,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(p.dx * w * rest, p.dy * h * rest),
          child: Transform.rotate(
            angle: p.turns * 2 * math.pi * rest,
            child: Transform.scale(
              scale: p.fromScale + (1 - p.fromScale) * v,
              child: Image.asset(
                'assets/images/logo/intro/${p.asset}.png',
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
