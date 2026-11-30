import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable, listEquals, visibleForTesting;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_budget.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_field.dart';

/// AI sahifasining "qum" halqasi (2026-11-18, foydalanuvchi: "juda silliq,
/// mayda-mayda qum zarralari; bosganda sochilib ketsin, keyin yana
/// yig'ilsin — wow effekt"; faqat ko'k va oq). Matematika — [SandField].
///
/// - Kirilganda 12 000 mayda zarra (4 GB va kam xotirali qurilmada — 5 000,
///   [SandBudget]) ko'rinib turgan ekran bo'ylab paydo bo'ladi
///   va spiral yo'llar bilan [assembleDuration] (3 s) da halqaga oqib keladi;
///   keyin [onAssembled] (masalan, savol maydoni chiqadi).
/// - Halqa sekin aylanadi (ichkarisi tezroq — tirik girdob), yengil nafas
///   oladi, zarralar miltillaydi, halqa bo'ylab oq "toj" yuradi; ortida
///   yumshoq ko'k nur.
/// - Halqa ustiga bosilsa (markazdan 1,35·R gacha): bosilgan nuqtadan zarba
///   to'lqini tarqaladi, qum oqim bo'lib butun ekranga sochiladi (tezlari —
///   silliq cho'ziladigan harakat izi bilan), nur va [presence] so'nadi; so'ng
///   zarralar bosilgan joydan boshlab navbat bilan, bitta girdob bo'lib,
///   aylanib turgan halqaga qaytadi. Sochilgan yoki qaytayotgan paytda
///   bosilsa — ayni joyidan yangi portlash (energiya to'planmaydi).
/// - Surish (ro'yxat, "tortib yangilash") buzilmaydi: bosish faqat halqa
///   maydonida va ostidagi ro'yxatga ham yetadi — barmoq siljisa, surish
///   yutadi; ro'yxat surilayotganda (to'xtatish uchun) bosilsa — portlash yo'q.
///
/// Vidjet butun sahifa maydonini egallaydi (zarralar ekran bo'ylab sochiladi);
/// halqa markazi — [center] (shu maydonga nisbatan, ro'yxat surilmagandagi
/// joyi), radiusi — [radius]. [scroll] berilsa, halqa ro'yxat bilan birga
/// suriladi. Hammasi bitta `drawRawAtlas` bilan chiziladi, zarra uchun kadr
/// ichida obyekt yaratilmaydi. Soat to'xtaydi (2026-11-21 — telefon qizimasin):
/// tab yashirin bo'lsa (`TickerMode`), halqa sokin bo'lib ekrandan butunlay
/// surilib ketganda va sokin halqaga [idleAfter] davomida tegilmaganda —
/// oxirgi kadr ekranda aynan qoladi, bosish, surish yoki bo'limga qaytish
/// (qayta yig'ilish) uni shu joyidan sakrashsiz davom ettiradi.
/// "Harakatni kamaytirish"da (iOS Reduce Motion ham) — darhol yig'ilgan va
/// harakatsiz, bosish sochmaydi.
class AiParticleOrb extends StatefulWidget {
  const AiParticleOrb({
    super.key,
    required this.center,
    required this.radius,
    this.onAssembled,
    this.presence,
    this.scroll,
    this.grains,
  });

  final Offset center;
  final double radius;
  final VoidCallback? onAssembled;

  /// Halqa qanchalik "bor" (0..1) — sochilganda 0 ga tushadi, qaytgach 1;
  /// halqa ichidagi yozuvni shunga qarab xiralashtirish uchun.
  final ValueNotifier<double>? presence;

  /// Halqa turgan ro'yxat (zarralar u bilan birga suriladi).
  final ScrollController? scroll;

  /// Zarralar soni (null — qurilmaga qarab, [SandBudget.grains]). Faqat
  /// birinchi qurilishda o'qiladi.
  final int? grains;

  static const assembleDuration = Duration(milliseconds: 3000);

  /// Sokin halqa (yig'ilish, portlash va "yonish" tugagach) shuncha vaqt
  /// tegilmasa (bosish, surish), soat dam oladi — kadr so'ralmaydi.
  static const idleAfter = Duration(seconds: 7);

  @override
  State<AiParticleOrb> createState() => AiParticleOrbState();
}

class AiParticleOrbState extends State<AiParticleOrb> with SingleTickerProviderStateMixin {
  late final _field = SandField(count: widget.grains ?? SandBudget.grains);
  final _frame = _Frame();
  final _paints = _GlowPaints();
  Ticker? _ticker;
  Duration _last = Duration.zero;
  double _now = 0;

  /// Tab yashirin bo'lganda ticker "jim" turadi, lekin vaqti o'tib boradi:
  /// qaytganda soat yashirin vaqtni sakrab o'tmasin.
  ValueListenable<TickerModeData>? _mode;
  bool _resync = false;
  ScrollController? _scroll;
  ui.Image? _atlas;
  List<Color>? _tones;
  bool _reduce = false;
  bool _started = false;
  bool _assembled = false;
  int _bursts = 0;

  /// Oxirgi surish (ichki soat bo'yicha) — dam olish vaqti shundan sanaladi.
  double _activeAt = double.negativeInfinity;

  /// Yig'ilib bo'lganmi ([onAssembled] chaqirilgan yoki chaqirilmoqda).
  bool get assembled => _assembled;

  /// Shu vaqtgacha nechta portlash bo'ldi.
  int get bursts => _bursts;

  @visibleForTesting
  SandField get field => _field;

  /// Soat yurib turibdimi (halqa sokin va ekrandan tashqarida yoki uzoq vaqt
  /// tegilmagan bo'lsa — yo'q).
  @visibleForTesting
  bool get ticking => _ticker?.isActive ?? false;

  /// Halqa shu paytdan (ichki soat, soniya) dam oladi, agar unga yana
  /// tegilmasa: sokin bo'lgach (yoki oxirgi surishdan) [AiParticleOrb.idleAfter].
  @visibleForTesting
  double get restAt => math.max(_field.quietAt, _activeAt) + AiParticleOrb.idleAfter.inMicroseconds / 1e6;

  /// Ichki soat (soniya; tab yashirin bo'lsa to'xtaydi) — testlar va
  /// ko'rinish (preview) kadrlarini aniq vaqtda olish uchun.
  double get now => _now;

  @override
  void initState() {
    super.initState();
    _listenScroll();
  }

  @override
  void didUpdateWidget(AiParticleOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scroll != widget.scroll) _listenScroll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cs = Theme.of(context).colorScheme;
    final tones = [
      cs.onPrimary,
      for (final k in const [0.88, 0.7, 0.48, 0.25, 0.08]) Color.lerp(cs.primary, cs.onPrimary, k)!,
    ];
    if (!listEquals(tones, _tones)) {
      _tones = tones;
      _field.setPalette([for (final c in tones) c.toARGB32() & 0xFFFFFF], cs.onPrimary.toARGB32() & 0xFFFFFF);
      _atlas?.dispose();
      _atlas = makeAtlas(cs.onPrimary);
    }
    final mode = TickerMode.getValuesNotifier(context);
    if (!identical(mode, _mode)) {
      _mode?.removeListener(_onMode);
      _mode = mode..addListener(_onMode);
    }
    // Android "Animatsiyalarni o'chirish" ham, iOS "Reduce Motion" ham.
    final reduce = reduceMotionOf(context);
    if (!_started) {
      _started = true;
      _reduce = reduce;
      replay();
    } else if (reduce != _reduce) {
      _reduce = reduce;
      if (reduce) {
        _ticker?.stop();
        _settle();
      } else {
        _activeAt = _now;
        _run();
      }
      _frame.advance(_now);
    }
  }

  @override
  void dispose() {
    _mode?.removeListener(_onMode);
    _scroll?.removeListener(_onScroll);
    _ticker?.dispose();
    _frame.dispose();
    _atlas?.dispose();
    super.dispose();
  }

  /// Zarralarni qaytadan sochib, yana yig'adi (masalan, bo'limga qaytilganda):
  /// qum ko'rinib turgan maydon bo'ylab paydo bo'ladi. Shu kadrning o'zida
  /// qo'llanadi — eski halqa (va uning nuri) bir kadr ham ko'rinmaydi.
  void replay() {
    _assembled = false;
    if (_reduce) {
      _settle();
    } else {
      _field.assemble(_now, viewTop: _scrollOffset);
      _run();
    }
    _frame.advance(_now);
  }

  /// [position] (shu vidjetga nisbatan) halqa maydonida bo'lsa — portlash.
  bool burstAt(Offset position) {
    final y = position.dy + _scrollOffset;
    if (!_field.hits(position.dx, y)) return false;
    if (_reduce || !_field.burst(position.dx, y, _now, viewTop: _scrollOffset)) return false;
    _bursts++;
    HapticFeedback.mediumImpact();
    _run();
    _frame.advance(_now);
    return true;
  }

  double get _scrollOffset {
    final s = widget.scroll;
    return s != null && s.hasClients && s.positions.length == 1 ? s.position.pixels : 0;
  }

  /// Bosish halqa maydonidami. Ro'yxat surilayotgan bo'lsa — yo'q: bunday
  /// bosish surishni to'xtatish uchun (ro'yxat bolalari ham bunda bosilmaydi).
  bool _hits(Offset position) {
    final s = widget.scroll;
    if (s != null && s.hasClients && s.positions.length == 1 && s.position.isScrollingNotifier.value) return false;
    return _field.hits(position.dx, position.dy + _scrollOffset);
  }

  void _run() {
    final ticker = _ticker ??= createTicker(_tick);
    if (ticker.isActive) return;
    _last = Duration.zero;
    ticker.start();
  }

  void _onMode() {
    if (_mode?.value.enabled ?? true) _resync = true;
  }

  void _listenScroll() {
    _scroll?.removeListener(_onScroll);
    _scroll = widget.scroll?..addListener(_onScroll);
  }

  /// Surish — faollik: dam olayotgan halqa yana jonlanadi (halqa ko'rinib
  /// tursa), dam olish vaqti uzayadi. To'xtagan soat shu joyidan davom
  /// etadi (vaqt asosida — sakrashsiz).
  void _onScroll() {
    if (!_started || _reduce) return;
    _activeAt = _now;
    if (!ticking && _field.ringVisible(_scrollOffset)) _run();
  }

  void _tick(Duration elapsed) {
    if (_resync) {
      _resync = false;
      _last = elapsed;
    }
    // Kadrlar orasidagi vaqt (uzun kadrdan keyin ham ≤ 0,1 s sakraydi).
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = elapsed;
    _now += dt;
    // Kadr boshida (qurishdan oldin) — tinglovchilar xavfsiz yangilanadi.
    widget.presence?.value = _field.presenceAt(_now);
    _checkAssembled();
    _frame.advance(_now);
    // Halqa sokin: ekrandan butunlay surilib ketgan yoki uzoq vaqt
    // tegilmagan — zarralarni behuda hisoblamaymiz, kadr so'ramaymiz. Shu
    // kadr ekranda aynan qoladi; bosish, surish yoki qayta yig'ilish soatni
    // shu joyidan davom ettiradi.
    if (_assembled && _now >= _field.quietAt && (_now >= restAt || !_field.ringVisible(_scrollOffset))) {
      _ticker?.stop();
    }
  }

  /// Darhol yig'ilgan holat ("Harakatni kamaytirish"). Qurish paytida ham
  /// chaqirilishi mumkin — [presence] keyingi kadrda yoziladi.
  void _settle() {
    _field.settle(_now);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.presence?.value = 1;
    });
    _checkAssembled();
  }

  /// Halqa yig'ilib bo'lgan bo'lsa — [onAssembled] (har yig'ilishda bir marta).
  void _checkAssembled() {
    if (_assembled || _now < _field.settledAt) return;
    _assembled = true;
    // Qurish paytida emas — keyingi kadrda.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onAssembled?.call();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Atlas: 0-qator — mayda nuqta (yorqin o'zak, juda xira nur); qolganlari —
  /// tez zarraning harakat izi: boshi aynan shu nuqta (o'ngda), orqasida
  /// ingichka, so'nib boruvchi dum. Oq — rangni har zarra beradi (`modulate`).
  @visibleForTesting
  static ui.Image makeAtlas(Color white) {
    const s = SandField.sprite;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    void dot(Offset c, double a, double k) {
      canvas.drawCircle(
        c,
        s / 2 * k,
        Paint()
          ..blendMode = BlendMode.lighten
          ..shader = ui.Gradient.radial(
            c,
            s / 2 * k,
            [
              white.withValues(alpha: a),
              white.withValues(alpha: 0.9 * a),
              white.withValues(alpha: 0.38 * a),
              white.withValues(alpha: 0.08 * a),
              white.withValues(alpha: 0.02 * a),
              white.withValues(alpha: 0),
            ],
            const [0, 0.16, 0.32, 0.5, 0.74, 1],
          ),
      );
    }

    for (var k = 0; k < SandField.spriteAspects.length; k++) {
      final cy = k * (s + SandField.spriteGap) + s / 2;
      final len = s * SandField.spriteAspects[k];
      if (k > 0) {
        final steps = ((len - s) * 2).round();
        for (var j = 0; j < steps; j++) {
          final u = j / steps;
          dot(Offset(s / 2 + (len - s) * u, cy), SandField.tailAlpha * u * u, SandField.tailWidth);
        }
      }
      // Bosh — 0-qatordagi nuqtaning aynan o'zi: nuqta ↔ iz almashganda
      // zarra kichraymaydi.
      dot(Offset(len - s / 2, cy), 1, 1);
    }
    return recorder.endRecording().toImageSync(SandField.atlasWidth.ceil(), SandField.atlasHeight.ceil());
  }

  @override
  Widget build(BuildContext context) {
    final tones = _tones!;
    return ExcludeSemantics(
      child: _RingHitArea(
        contains: _hits,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTapUp: (d) => burstAt(d.localPosition),
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _SandPainter(
                  field: _field,
                  frame: _frame,
                  atlas: _atlas,
                  center: widget.center,
                  radius: widget.radius,
                  scroll: widget.scroll,
                  pixelRatio: MediaQuery.devicePixelRatioOf(context),
                  paints: _paints,
                  glow: Theme.of(context).colorScheme.primary,
                  light: tones[3],
                  white: tones[0],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kadr signali: soat yangilanganda chizuvchi qayta chizadi.
class _Frame extends ChangeNotifier {
  double t = 0;

  void advance(double now) {
    t = now;
    notifyListeners();
  }
}

/// Bosishni faqat halqa maydonida oladi va ostidagi ro'yxatga ham o'tkazadi
/// (shaffof): barmoq siljisa ro'yxat suriladi, "tortib yangilash" ishlaydi.
class _RingHitArea extends SingleChildRenderObjectWidget {
  const _RingHitArea({required this.contains, super.child});

  final bool Function(Offset position) contains;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRingHitArea(contains);

  @override
  void updateRenderObject(BuildContext context, _RenderRingHitArea renderObject) {
    renderObject.contains = contains;
  }
}

class _RenderRingHitArea extends RenderProxyBox {
  _RenderRingHitArea(this.contains);

  bool Function(Offset position) contains;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (contains(position)) super.hitTest(result, position: position);
    return false;
  }
}

/// Halqa nuri bo'yoqlari: kirishlari o'zgarmasa qayta yasalmaydi (sokin
/// halqada har kadr bir xil — gradient va bo'yoq yaratilmaydi).
class _GlowPaints {
  Offset _c = Offset.infinite;
  double _r = 0;
  Color? _glow;
  Color? _light;
  double _k = double.nan;
  double _haze = double.nan;
  final _outer = Paint();
  final _band = Paint()..blendMode = BlendMode.plus;
  final _fog = Paint();

  static const _outerStops = [0.0, 0.4, 0.52, 0.59, 0.7, 1.0];
  static const _bandStops = [0.74, 0.835, 0.93];
  static const _fogStops = [0.0, 0.45, 1.0];

  void _check(Offset c, double r, Color glow, Color light) {
    if (c == _c && r == _r && glow == _glow && light == _light) return;
    _c = c;
    _r = r;
    _glow = glow;
    _light = light;
    _k = double.nan;
    _haze = double.nan;
  }

  /// Halqa ortidagi nur va halqa chizig'idagi tasma ([k] — yorqinligi).
  (Paint, Paint) ring(Offset c, double r, Color glow, Color light, double k) {
    _check(c, r, glow, light);
    if (k != _k) {
      _k = k;
      _outer.shader = ui.Gradient.radial(c, r * 1.7, [
        glow.withValues(alpha: 0),
        glow.withValues(alpha: 0.05 * k),
        glow.withValues(alpha: 0.2 * k),
        glow.withValues(alpha: 0.34 * k),
        glow.withValues(alpha: 0.14 * k),
        glow.withValues(alpha: 0),
      ], _outerStops);
      _band.shader = ui.Gradient.radial(c, r * 1.2, [
        light.withValues(alpha: 0),
        light.withValues(alpha: 0.13 * k),
        light.withValues(alpha: 0),
      ], _bandStops);
    }
    return (_outer, _band);
  }

  /// Qum sochilgandagi keng, xira tuman ([haze] — kuchi).
  Paint fog(Offset c, double r, Color glow, Color light, double haze) {
    _check(c, r, glow, light);
    if (haze != _haze) {
      _haze = haze;
      _fog.shader = ui.Gradient.radial(c, r * 2.8, [
        glow.withValues(alpha: 0.18 * haze),
        glow.withValues(alpha: 0.1 * haze),
        glow.withValues(alpha: 0),
      ], _fogStops);
    }
    return _fog;
  }
}

class _SandPainter extends CustomPainter {
  _SandPainter({
    required this.field,
    required this.frame,
    required this.atlas,
    required this.center,
    required this.radius,
    required this.scroll,
    required this.pixelRatio,
    required this.paints,
    required this.glow,
    required this.light,
    required this.white,
  }) : super(repaint: scroll == null ? frame : Listenable.merge([frame, scroll]));

  final SandField field;
  final _Frame frame;
  final ui.Image? atlas;
  final Offset center;
  final double radius;
  final ScrollController? scroll;
  final double pixelRatio;
  final _GlowPaints paints;
  final Color glow;
  final Color light;
  final Color white;

  static final _grains = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final image = atlas;
    if (image == null || size.isEmpty) return;
    final s = scroll;
    final dy = s != null && s.hasClients && s.positions.length == 1 ? s.position.pixels : 0.0;
    final t = frame.t;
    canvas.save();
    canvas.translate(0, -dy);
    field.layout(size.width, size.height, center.dx, center.dy, radius, pixelRatio: pixelRatio);
    _paintGlow(canvas, t);
    _paintShock(canvas, t);
    field.evaluate(t);
    final m = field.spriteCount;
    canvas.drawRawAtlas(
      image,
      Float32List.sublistView(field.transforms, 0, m * 4),
      Float32List.sublistView(field.rects, 0, m * 4),
      Int32List.sublistView(field.colors, 0, m),
      BlendMode.modulate,
      null,
      _grains,
    );
    canvas.restore();
  }

  /// Halqa ortidagi yumshoq ko'k nur (gradient — xiralashtirishsiz, arzon) va
  /// halqa chizig'idagi ingichka yorqinroq tasma. Halqa yig'ilib bo'lganda
  /// bir zum yorqinroq "yonadi".
  void _paintGlow(Canvas canvas, double t) {
    final p = field.presenceAt(t);
    final k = p * (1 + 0.35 * field.igniteAt(t));
    final c = Offset(field.centerX, field.centerY);
    final r = field.radius;
    // Qum sochilganda halqa nuri o'rniga keng, xira tuman (energiya
    // tarqaldi); halqa qaytgach yana yig'iladi.
    final haze = t >= field.burstT && t < field.settledAt ? 1 - p : 0.0;
    if (haze > 0.004) canvas.drawCircle(c, r * 2.8, paints.fog(c, r, glow, light, haze));
    if (k <= 0.004) return;
    final (outer, band) = paints.ring(c, r, glow, light, k);
    canvas.drawCircle(c, r * 1.7, outer);
    canvas.drawCircle(c, r * 1.2, band);
  }

  /// Bosilgan nuqtadan tarqaluvchi zarba to'lqini (zarralar aynan u yetganda
  /// turtki oladi va yonadi) va bir zumlik chaqnash. To'lqin chegarasi
  /// yumshoq va tez so'nadi — "shisha pufak" emas, qum ichidagi to'lqin.
  void _paintShock(Canvas canvas, double t) {
    final age = t - field.burstT;
    if (age < 0 || age > 0.5) return;
    final c = Offset(field.burstX, field.burstY);
    final r = field.radius;
    final reach = SandField.shockReach * r;
    if (age < 0.35) {
      final f = 1 - age / 0.35;
      final fr = r * (0.22 + 0.2 * age / 0.35);
      canvas.drawCircle(
        c,
        fr,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            c,
            fr,
            [white.withValues(alpha: 0.42 * f * f), light.withValues(alpha: 0.1 * f * f), light.withValues(alpha: 0)],
            const [0, 0.3, 1],
          ),
      );
    }
    final front = reach * (1 - math.exp(-age / SandField.shockTau));
    final fade = math.pow(1 - math.min(1.0, age / 0.45), 2).toDouble();
    if (front < 4 || fade <= 0.01) return;
    final width = 14 + 26 * math.min(1.0, age / 0.4);
    final outer = front + 14;
    final inner = math.max(0.0, front - width) / outer;
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          c,
          outer,
          [
            light.withValues(alpha: 0),
            light.withValues(alpha: 0.06 * fade),
            white.withValues(alpha: 0.12 * fade),
            light.withValues(alpha: 0),
          ],
          [inner, (inner * 0.4 + front / outer * 0.6), front / outer, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_SandPainter old) =>
      old.field != field ||
      old.atlas != atlas ||
      old.center != center ||
      old.radius != radius ||
      old.scroll != scroll ||
      old.pixelRatio != pixelRatio ||
      old.glow != glow ||
      old.light != light ||
      old.white != white;
}
