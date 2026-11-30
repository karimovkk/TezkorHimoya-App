import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/tour_art.dart';

/// Robot qo'llari nima qilyapti.
enum RobotGesture {
  /// Salom: o'ng qo'l bir necha marta silkinadi, keyin "tushuntiradi"
  /// (kaft bilan yumshoq aylanma imo).
  hello,

  /// Ko'rsatadi: o'ng qo'l [TourRobot.aim] ga buriladi va unga "turtib"
  /// turadi; barmoq uchi — strelka boshi ([RobotLayout.tip]).
  point,
}

/// Robot bo'laklarining joylashuvi — eni [w] ga nisbatan. Rasm va hisob
/// (barmoq uchi, ko'z, qo'l markazlari) bitta joyda, shuning uchun strelka
/// aynan barmoqdan chiqadi.
class RobotLayout {
  const RobotLayout(this.w);

  final double w;

  /// Robot qutisining bo'yi.
  double get height => w * 1.16;

  Rect get body =>
      Rect.fromCenter(center: Offset(w * 0.5, w * 0.8), width: w * 0.5, height: w * 0.5 / TourArt.robotBodyAspect);

  Rect get head =>
      Rect.fromCenter(center: Offset(w * 0.5, w * 0.3), width: w * 0.6, height: w * 0.6 / TourArt.robotHeadAspect);

  /// Ekranda chapdagi erkin qo'l (ko'zgudagidek) — markazi.
  Offset get leftRest => Offset(w * 0.15, w * 0.84);

  /// "Tushuntirish": chap kaft (ko'zgudagidek) va o'ng kaft — markazlari
  /// (har xil balandlikda).
  Offset get leftPresent => Offset(w * 0.08, w * 0.78);
  Offset get rightPresent => Offset(w * 0.93, w * 0.68);

  /// Salom paytida qo'l ko'tarilgan joy (bosh yonida).
  Offset get waveHand => Offset(w * 0.92, w * 0.36);

  double get handWidth => w * 0.24;
  double get pointWidth => w * 0.32;
  double get presentWidth => w * 0.32;
  double get restWidth => w * 0.2;

  /// Ko'rsatayotgan qo'lning "yelkasi" — qo'l shu nuqtadan nishon tomonga chiqadi.
  Offset get shoulder => Offset(w * 0.84, w * 0.64);

  /// Tepaga ko'rsatganda qo'l tikdan kamida shuncha o'ngga og'adi (yo'nalishning
  /// yotiq ulushi, ≈ 24°). Nishon robotning tepasida yoki chap tepasida bo'lsa
  /// (2026-11-21: bosh sahifadagi birinchi karta — "Xizmatlar") qo'l robotning
  /// o'z boshi ustiga — visor va quloqchinga — burilib, strelka boshi ortidan
  /// chiqardi; endi barmoq yuqori-o'ngdagi bo'sh joyga qaraydi, strelka esa
  /// egilib nishonga kiradi. Bosh va ko'zlar baribir aynan nishonga qaraydi.
  static const minLean = 0.4;

  /// Ko'rsatayotgan qo'l yo'nalishi (birlik vektor; nishon yo'q yoki juda
  /// yaqin — o'ngga): nishon tomon, tepaga ko'rsatganda [minLean] dan kam
  /// og'maydi.
  Offset dirTo(Offset aim) {
    final v = aim - shoulder;
    final l = v.distance;
    if (l < 1) return const Offset(1, 0);
    final d = v / l;
    if (d.dy < 0 && d.dx < minLean) return Offset(minLean, -math.sqrt(1 - minLean * minLean));
    return d;
  }

  /// Ko'rsatayotgan qo'l markazi.
  Offset pointHand(Offset aim) => shoulder + dirTo(aim) * (w * 0.18);

  /// Barmoq uchi (strelka boshi) — qo'l rasmi nishonga burilgandan keyin.
  Offset tip(Offset aim) {
    final d = dirTo(aim);
    final angle = math.atan2(d.dy, d.dx);
    final ph = pointWidth / TourArt.robotPointAspect;
    final local = Offset((TourArt.robotPointTip.dx - 0.5) * pointWidth, (TourArt.robotPointTip.dy - 0.5) * ph);
    return pointHand(aim) + _rotate(local, angle);
  }

  static Offset _rotate(Offset v, double a) =>
      Offset(v.dx * math.cos(a) - v.dy * math.sin(a), v.dx * math.sin(a) + v.dy * math.cos(a));
}

/// "Tezkor Himoya" yordamchi roboti (2026-11-17, foydalanuvchi: "qimirlab
/// turadigan 3D robot qilib ko'r, qo'li bilan tushuntirib bera olsin";
/// avvalgi qalqon maskoti "bolalarcha" deb rad etilgan).
///
/// Bo'laklar — ChatGPT'da loyiha ranglarida yasalgan 3D render (`design/tour/`
/// → `assets/images/tour/robot_*.png`): tana, bosh (visor bo'sh), ochiq kaft,
/// ko'rsatayotgan qo'l. Ilovada jonlantiriladi:
/// - havoda suzadi, tagida ko'k nur "nafas oladi";
/// - boshi [aim] ga buriladi (perspektivali 3D burilish), ko'zlari — kod bilan
///   chiziladigan ko'k LED'lar — o'sha tomonga qaraydi va vaqti-vaqti bilan
///   miltillaydi;
/// - qo'llari: [RobotGesture.hello] — o'ng qo'l bosh yonida silkinadi (chap
///   qo'l erkin osilib turadi), keyin ikkala kaft yuqoriga ochilib, har xil
///   maromda "tushuntiradi"; [RobotGesture.point] — o'ng qo'l nishonga burilib
///   ko'rsatadi, chap qo'l erkin (foydalanuvchi: ikkala kaft bir xil
///   ko'tarilgani "taslim bo'lgan"dek ko'rinardi — tuzatilgan);
/// - [appear] 0→1: tana pastdan ko'tariladi, bosh ustidan tushadi, qo'llar
///   yon tomondan uchib keladi, ko'zlar yonadi.
///
/// Cheksiz emas (2026-11-21, unumdorlik: oyna yoki ko'rsatkich ochiq turganda
/// 60 kadr/s chizilardi): paydo bo'lgandan [liveFor] o'tib robot tinchlanadi —
/// oxirgi [calmFor] da harakat asta so'nadi va u "Harakatni kamaytirish"dagi
/// holatida (suzish siklining boshi; ko'zlar ochiq) turib qoladi; keyin kadr
/// so'ralmaydi. "Harakatni kamaytirish"da (iOS va Android) — darhol shu holatda.
class TourRobot extends StatefulWidget {
  const TourRobot({super.key, required this.width, this.gesture = RobotGesture.hello, this.aim, this.appear = 1});

  /// Robot shuncha vaqt "tirik" (paydo bo'lishdan boshlab), so'ng tinch turadi.
  static const liveFor = Duration(milliseconds: 5000);

  /// Shundan oxirgi qismi — harakat asta so'nadi (keskin qotib qolmaydi).
  static const calmFor = Duration(milliseconds: 900);

  /// Suzish siklining davri (miltillash ham shu siklda ikki marta).
  static const cycle = Duration(milliseconds: 4800);

  final double width;
  final RobotGesture gesture;

  /// Qaraydigan va ko'rsatadigan nuqta (robot qutisiga nisbatan); null — oldinga.
  final Offset? aim;
  final double appear;

  @override
  State<TourRobot> createState() => _TourRobotState();
}

class _TourRobotState extends State<TourRobot> with TickerProviderStateMixin {
  /// "Tirik" harakat vaqti (0 → [TourRobot.liveFor]); oxirida harakat so'nadi.
  late final AnimationController _idle = AnimationController(vsync: this, duration: TourRobot.liveFor);

  /// Salom (bir marta, robot yig'ilib bo'lgach).
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  bool _reduce = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduce = reduceMotionOf(context);
    if (_reduce) {
      _wave.value = 1;
      _idle.value = 1;
      return;
    }
    _idle.forward();
    _maybeWave();
  }

  @override
  void didUpdateWidget(TourRobot old) {
    super.didUpdateWidget(old);
    _maybeWave();
  }

  void _maybeWave() {
    if (_reduce || widget.gesture != RobotGesture.hello) return;
    if (widget.appear >= 0.98 && _wave.status == AnimationStatus.dismissed) _wave.forward();
  }

  @override
  void dispose() {
    _idle.dispose();
    _wave.dispose();
    super.dispose();
  }

  static double _span(double v, double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  static double _sec(Duration d) => d.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final lay = RobotLayout(widget.width);
    final w = widget.width;
    return SizedBox(
      width: w,
      height: lay.height,
      child: AnimatedBuilder(
        animation: Listenable.merge([_idle, _wave]),
        builder: (context, _) {
          // Paydo bo'lgandan beri o'tgan vaqt; oxirgi [TourRobot.calmFor] da harakat
          // kuchi ([amp]) 1 → 0: har tebranish sikl boshidagi qiymatiga ([osc], t = 0)
          // yumshoq qaytadi — "Harakatni kamaytirish"dagi holat.
          final s = _idle.value * _sec(TourRobot.liveFor);
          final calmFrom = _sec(TourRobot.liveFor - TourRobot.calmFor);
          final amp = _reduce
              ? 0.0
              : 1 - Curves.easeInOut.transform(((s - calmFrom) / _sec(TourRobot.calmFor)).clamp(0.0, 1.0));
          final t = s / _sec(TourRobot.cycle) * 2 * math.pi;
          double osc(double k, double phase) => math.sin(phase) + (math.sin(t * k + phase) - math.sin(phase)) * amp;
          final a = widget.appear;
          final aBody = _span(a, 0, 0.6, Curves.easeOutCubic);
          final aHead = _span(a, 0.2, 0.85, Curves.easeOutBack);
          final aHands = _span(a, 0.4, 1, Curves.easeOutBack);
          final aEyes = _span(a, 0.75, 1);
          final aim = widget.aim ?? Offset(w * 0.5, lay.height * 1.6);

          // Butun gavda suzadi; bosh biroz kechikib.
          final hover = osc(1, 0) * w * 0.018;
          final headHover = osc(1, -0.7) * w * 0.022;

          // Bosh nishonga buriladi (perspektivali 3D).
          final hc = lay.head.center;
          final dx = ((aim.dx - hc.dx) / w).clamp(-1.0, 1.0);
          final dy = ((aim.dy - hc.dy) / w).clamp(-1.0, 1.0);
          final yaw = dx * 0.32 + osc(0.5, 0) * 0.04;
          final pitch = -dy * 0.16;
          final roll = dx * 0.05 + osc(1, 1.3) * 0.02;

          // Miltillash: siklda ikki marta, ~140 ms (ikkinchisi tinchlanish boshiga
          // to'g'ri keladi — yarmida uzilmaydi; [TourRobot.liveFor] da ko'zlar ochiq).
          final cyclePhase = (s / _sec(TourRobot.cycle)) % 1.0;
          double blinkAt(double phase) {
            final p = (cyclePhase - phase) * TourRobot.cycle.inMilliseconds / 140;
            return p >= 0 && p <= 1 ? math.sin(p * math.pi) : 0;
          }

          final blink = _reduce ? 0.0 : math.max(blinkAt(0.31), blinkAt(0.84));

          Widget img(String asset, double width) => Image.asset(
            asset,
            width: width,
            fit: BoxFit.contain,
            cacheWidth: (width * dpr).round(),
            excludeFromSemantics: true,
          );

          Widget at(Offset center, double width, double height, Widget child) => Positioned(
            left: center.dx - width / 2,
            top: center.dy - height / 2,
            width: width,
            height: height,
            child: child,
          );

          final glow = Positioned(
            left: lay.body.center.dx - w * 0.3,
            top: lay.body.bottom - w * 0.07 + hover * 0.4,
            width: w * 0.6,
            height: w * 0.16,
            child: Opacity(
              opacity: (aBody * (0.55 + 0.25 * osc(2, 0))).clamp(0.0, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [cs.primary.withValues(alpha: 0.75), cs.primary.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          );

          final body = Positioned.fromRect(
            rect: lay.body.shift(Offset(0, hover + (1 - aBody) * w * 0.35)),
            child: Opacity(
              opacity: aBody,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0014)
                  ..rotateY(yaw * 0.35)
                  ..rotateZ(osc(1, 0.4) * 0.015),
                child: img(TourArt.robotBody, lay.body.width),
              ),
            ),
          );

          final head = Positioned.fromRect(
            rect: lay.head.shift(Offset(0, headHover - (1 - aHead) * w * 0.3)),
            child: Opacity(
              opacity: aHead.clamp(0.0, 1.0),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0016)
                  ..rotateY(yaw)
                  ..rotateX(pitch)
                  ..rotateZ(roll),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    img(TourArt.robotHead, lay.head.width),
                    CustomPaint(
                      painter: _EyesPainter(
                        visor: TourArt.robotVisor,
                        look: Offset(dx, dy),
                        blink: blink,
                        on: aEyes,
                        core: Color.lerp(cs.primary, cs.onPrimary, 0.55)!,
                        glow: cs.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          /// Qo'l rasmi: markazi [c], eni [hw], burchagi [angle] (burilish nuqtasi
          /// [pivot]), [mirror] — ko'zgudagidek (chap qo'l), [alpha] — ko'rinishi.
          Widget hand(
            String asset,
            double aspect,
            double hw,
            Offset c,
            double angle, {
            bool mirror = false,
            double alpha = 1,
            Alignment pivot = Alignment.center,
          }) {
            if (alpha <= 0.001) return const SizedBox.shrink();
            return at(
              c,
              hw,
              hw / aspect,
              Opacity(
                opacity: (alpha * aHands).clamp(0.0, 1.0),
                child: Transform(
                  alignment: pivot,
                  transform: Matrix4.identity()
                    ..rotateZ(angle)
                    ..scaleByDouble(mirror ? -1 : 1, 1, 1, 1),
                  child: img(asset, hw),
                ),
              ),
            );
          }

          // Qo'llar yon tomondan uchib keladi.
          final flyL = Offset(-(1 - aHands) * w * 0.4, 0);
          final flyR = Offset((1 - aHands) * w * 0.4, 0);
          final restL = lay.leftRest + flyL + Offset(0, osc(1, 2.1) * w * 0.02);
          final restAngle = osc(1, 0.9) * 0.06;

          final List<Widget> hands;
          if (widget.gesture == RobotGesture.point) {
            // Ko'rsatadi: o'ng qo'l nishonga, chap qo'l erkin osilib turadi.
            final d = lay.dirTo(aim);
            final angle = math.atan2(d.dy, d.dx);
            final jab = (0.5 + 0.5 * math.sin(t * 3)) * w * 0.025 * amp;
            hands = [
              hand(TourArt.robotRest, TourArt.robotRestAspect, lay.restWidth, restL, restAngle, mirror: true),
              hand(
                TourArt.robotPoint,
                TourArt.robotPointAspect,
                lay.pointWidth,
                lay.pointHand(aim) + d * jab + flyR,
                angle,
              ),
            ];
          } else {
            // Salom: o'ng qo'l bosh yonida ko'tarilib silkinadi (chap qo'l erkin);
            // keyin ikkala kaft yuqoriga ochilib "tushuntiradi" — har xil
            // balandlikda va maromda, gapirayotgan odamning qo'llaridek.
            final wv = _wave.value;
            final up = _span(wv, 0, 0.16, Curves.easeOut) * (1 - _span(wv, 0.8, 1, Curves.easeInOut));
            final talk = _reduce ? 1.0 : _span(wv, 0.78, 1, Curves.easeInOut);
            final shake = math.sin(wv * math.pi * 2 * 3.5) * 0.42 * up;
            final waveC = Offset.lerp(lay.rightPresent, lay.waveHand, up)! + flyR;
            final talkR = osc(2, 0);
            final talkL = osc(2, 1.7);
            hands = [
              hand(
                TourArt.robotRest,
                TourArt.robotRestAspect,
                lay.restWidth,
                restL,
                restAngle,
                mirror: true,
                alpha: 1 - talk,
              ),
              hand(
                TourArt.robotPresent,
                TourArt.robotPresentAspect,
                lay.presentWidth,
                lay.leftPresent + flyL + Offset(0, talkL * w * 0.022),
                -0.12 + talkL * 0.07,
                mirror: true,
                alpha: talk,
              ),
              hand(
                TourArt.robotHand,
                TourArt.robotHandAspect,
                lay.handWidth,
                waveC,
                0.12 + shake,
                alpha: 1 - talk,
                pivot: Alignment.bottomCenter,
              ),
              hand(
                TourArt.robotPresent,
                TourArt.robotPresentAspect,
                lay.presentWidth,
                lay.rightPresent + flyR + Offset(0, talkR * w * 0.025),
                0.1 + talkR * 0.08,
                alpha: talk,
              ),
            ];
          }

          return Stack(clipBehavior: Clip.none, children: [glow, body, head, ...hands]);
        },
      ),
    );
  }
}

/// Visor ustidagi ikki LED ko'z: yumaloq kapsula, ko'k nur bilan; [look]
/// tomonga suriladi, [blink] da yumiladi, [on] da yonadi.
class _EyesPainter extends CustomPainter {
  _EyesPainter({
    required this.visor,
    required this.look,
    required this.blink,
    required this.on,
    required this.core,
    required this.glow,
  });

  /// Visor to'rtburchagi (bosh rasmiga nisbatan, 0..1).
  final Rect visor;
  final Offset look;
  final double blink;
  final double on;
  final Color core;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (on <= 0) return;
    final v = Rect.fromLTRB(
      visor.left * size.width,
      visor.top * size.height,
      visor.right * size.width,
      visor.bottom * size.height,
    );
    final ew = v.width * 0.13;
    final eh = v.height * 0.46 * (1 - 0.88 * blink);
    final shift = Offset(look.dx * v.width * 0.1, look.dy * v.height * 0.12);
    for (final fx in const [0.36, 0.64]) {
      final c = Offset(v.left + v.width * fx, v.center.dy) + shift;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: ew, height: eh), Radius.circular(ew / 2));
      canvas.drawRRect(
        r.inflate(ew * 0.35),
        Paint()
          ..color = glow.withValues(alpha: 0.55 * on)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, ew * 0.5),
      );
      canvas.drawRRect(r, Paint()..color = core.withValues(alpha: on));
    }
  }

  @override
  bool shouldRepaint(_EyesPainter old) =>
      old.look != look || old.blink != blink || old.on != on || old.core != core || old.glow != glow;
}
