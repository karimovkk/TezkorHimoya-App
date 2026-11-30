import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Daftar varag'idek almashish (2026-11-24, egasi: "keyingi oyga o'tkazilsa …
/// xuddi daftar ochilgandek silliq animatsiya bo'lsin" — `design/references/
/// image copy 57.png`): varaqning TEPA cheti — ilmoq (spiral halqalar joyida
/// qoladi, ular varaqlardan tashqarida chiziladi).
///
/// - [page] oldinga o'zgarsa ([compare] manfiy: eski < yangi) — joriy varaq
///   pastki chetidan ko'tariladi, ko'zga yaqinlashib (perspektiva) ilmoq
///   tomon aylanadi va halqalar ustida so'nib yo'qoladi; aylangan sari
///   qorayadi, pastki chetida yengil yaltirash; ostidan yangi varaq ochiladi,
///   unga ko'tarilayotgan varaqning soyasi tushadi.
/// - Orqaga — oldingi varaq ilmoq tomondan tushib, joriysining ustiga
///   yopiladi (o'sha harakat teskari).
/// - ~520 ms, `easeInOutCubic`. Tez-tez bosilsa varaqlar ketma-ket uchadi
///   (ko'pi bilan [maxInFlight] tasi, eng eskisi darhol joyiga tushadi);
///   yo'nalish o'zgarsa uchayotgan varaq orqaga qaytadi — sakrash yo'q.
/// - "Harakatni kamaytirish"da — tez so'nib almashish ([fadeDuration]).
/// - Tinch turganda kadr so'ralmaydi (faqat almashish paytida soat yuradi).
///
/// Varaqlar ([child]) bir xil o'lchamda bo'lishi kerak (masalan, doim 6
/// haftali oy to'ri). Almashish paytida ostidagi varaq bosilmaydi
/// ([blockInputWhileFlipping]); ekran o'quvchi faqat kelayotgan (yangi)
/// varaqni ko'radi.
///
/// ```dart
/// PageFlip<DateTime>(
///   page: month,                       // DateTime — o'zi solishtiriladi
///   borderRadius: BorderRadius.circular(28),
///   child: MonthPage(month: month),
/// )
/// ```
class PageFlip<T extends Object> extends StatefulWidget {
  const PageFlip({
    super.key,
    required this.page,
    required this.child,
    this.compare,
    this.duration = defaultDuration,
    this.curve = Curves.easeInOutCubic,
    this.borderRadius = BorderRadius.zero,
    this.depth = defaultDepth,
    this.eye = defaultEye,
    this.shade = defaultShade,
    this.sheen = defaultSheen,
    this.maxInFlight = 3,
    this.fadeDuration = const Duration(milliseconds: 160),
    this.blockInputWhileFlipping = true,
  });

  /// Joriy varaq kaliti (masalan, oyning 1-kuni).
  final T page;

  /// [page] ning varag'i (oldingisi almashish tugaguncha saqlanadi).
  final Widget child;

  /// Tartib: manfiy — `a` `b` dan oldin (oldinga varaqlash). null — [Comparable].
  final int Function(T a, T b)? compare;
  final Duration duration;
  final Curve curve;

  /// Varaq burchaklari (soya va qoraytirish shu shaklda).
  final BorderRadius borderRadius;

  /// Perspektiva kuchi (varaq balandligiga nisbatan): 0,08 — pastki chet ko'pi
  /// bilan ~9% kattalashadi (16 pt chetli telefonda ekrandan chiqmaydi).
  final double depth;

  /// Ko'z balandligi (varaq balandligining ulushi, tepadan): ko'z ilmoqdan
  /// sal pastda — ko'tarilgan varaq uchi halqalar ustiga chiqadi.
  final double eye;

  /// Aylangan varaqning eng ko'p qorayishi (0..1).
  final double shade;

  /// Pastki chetdagi yaltirash (0..1).
  final double sheen;

  /// Bir vaqtda uchayotgan varaqlar soni.
  final int maxInFlight;

  /// "Harakatni kamaytirish"dagi so'nish.
  final Duration fadeDuration;

  /// Almashish paytida varaqni bosib bo'lmaydi (eski oyning kuni tanlanib qolmasin).
  final bool blockInputWhileFlipping;

  static const defaultDuration = Duration(milliseconds: 520);
  static const defaultDepth = 0.08;
  static const defaultEye = 0.2;
  static const defaultShade = 0.42;
  static const defaultSheen = 0.1;

  @override
  State<PageFlip<T>> createState() => _PageFlipState<T>();
}

/// Varaqning holati.
enum _Kind { base, lift, drop, fade }

/// Stopkadagi bitta varaq.
class _Sheet<T> {
  _Sheet(this.page, this.child, this.key);

  final T page;
  Widget child;
  final Key key;
  _Kind kind = _Kind.base;
  AnimationController? controller;
  CurvedAnimation? curved;

  /// 0 — tekis yotibdi, 1 — ilmoqqa yetib so'ndi.
  Animation<double> fold = kAlwaysDismissedAnimation;

  /// So'nish ("Harakatni kamaytirish"): 1 → 0.
  Animation<double>? fade;

  /// Yo'nalishi teskariga burilgan (oldinga ↔ orqaga).
  bool reversed = false;

  /// Shu varaq joyiga tushadimi (ko'rinadigan bo'ladi).
  bool get coming => (kind == _Kind.drop && !reversed) || (kind == _Kind.lift && reversed);
}

class _PageFlipState<T extends Object> extends State<PageFlip<T>> with TickerProviderStateMixin {
  var _serial = 0;
  late _Sheet<T> _base = _Sheet<T>(widget.page, widget.child, ValueKey<int>(_serial++));

  /// Uchayotgan varaqlar — pastdan tepaga (chizish tartibi).
  final _flying = <_Sheet<T>>[];

  /// Kelayotgan (yoki turgan) varaq — [PageFlip.page] niki.
  _Sheet<T> get _target {
    for (var i = _flying.length - 1; i >= 0; i--) {
      if (_flying[i].coming) return _flying[i];
    }
    return _base;
  }

  int _order(T a, T b) {
    final c = widget.compare;
    if (c != null) return c(a, b);
    if (a is Comparable) return a.compareTo(b);
    return -1;
  }

  @override
  void didUpdateWidget(PageFlip<T> old) {
    super.didUpdateWidget(old);
    if (widget.page == old.page) {
      _target.child = widget.child;
      return;
    }
    if (reduceMotionOf(context) || widget.duration == Duration.zero) {
      _crossfade();
      return;
    }
    if (_order(old.page, widget.page) <= 0) {
      _forward();
    } else {
      _backward();
    }
    _trim();
  }

  /// Oldinga: joriy varaq ko'tarilib ketadi, ostida — yangisi.
  void _forward() {
    if (_flying.length == 1) {
      final s = _flying.single;
      // Tushayotgan varaq qaytib ketadi (ostidagi sahifaga qaytildi).
      if (s.kind == _Kind.drop && !s.reversed && _base.page == widget.page) {
        s.reversed = true;
        s.controller?.reverse();
        _base.child = widget.child;
        return;
      }
      // Qaytayotgan varaq yana ko'tariladi.
      if (s.kind == _Kind.lift && s.reversed && _base.page == widget.page) {
        s.reversed = false;
        s.controller?.forward();
        _base.child = widget.child;
        return;
      }
    }
    if (!_flying.every((s) => s.kind == _Kind.lift && !s.reversed)) _settleAll();
    final old = _base;
    _base = _Sheet<T>(widget.page, widget.child, ValueKey<int>(_serial++));
    _start(old, _Kind.lift);
    // Yangi ko'tarilayotgan varaq oldingilarining OSTIDA (ular oldinroq yuqorida edi).
    _flying.insert(0, old);
  }

  /// Orqaga: oldingi varaq tepadan tushib, joriysini yopadi.
  void _backward() {
    if (_flying.length == 1) {
      final s = _flying.single;
      // Ko'tarilayotgan varaq qaytib tushadi.
      if (s.kind == _Kind.lift && !s.reversed && s.page == widget.page) {
        s
          ..reversed = true
          ..child = widget.child;
        s.controller?.reverse();
        return;
      }
      // Qaytib ketayotgan varaq yana tushadi.
      if (s.kind == _Kind.drop && s.reversed && s.page == widget.page) {
        s
          ..reversed = false
          ..child = widget.child;
        s.controller?.forward();
        return;
      }
    }
    if (!_flying.every((s) => s.kind == _Kind.drop && !s.reversed)) _settleAll();
    final s = _Sheet<T>(widget.page, widget.child, ValueKey<int>(_serial++));
    _start(s, _Kind.drop);
    _flying.add(s);
  }

  /// "Harakatni kamaytirish": eski varaq tez so'nadi.
  void _crossfade() {
    _settleAll();
    final old = _base;
    _base = _Sheet<T>(widget.page, widget.child, ValueKey<int>(_serial++));
    final c = AnimationController(vsync: this, duration: widget.fadeDuration);
    final curved = CurvedAnimation(parent: c, curve: Curves.easeOut);
    old
      ..kind = _Kind.fade
      ..controller = c
      ..curved = curved
      ..fade = ReverseAnimation(curved);
    c.addStatusListener((status) => _onStatus(old, status));
    _flying.add(old);
    c.forward();
  }

  void _start(_Sheet<T> s, _Kind kind) {
    final c = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(parent: c, curve: widget.curve);
    s
      ..kind = kind
      ..controller = c
      ..curved = curved
      ..reversed = false
      ..fold = kind == _Kind.drop ? ReverseAnimation(curved) : curved;
    c.addStatusListener((status) => _onStatus(s, status));
    c.forward();
  }

  void _onStatus(_Sheet<T> s, AnimationStatus status) {
    if (!mounted || !_flying.contains(s)) return;
    final done = status == AnimationStatus.completed;
    final back = status == AnimationStatus.dismissed;
    if (!done && !back) return;
    // Ko'tarilayotgan: oxiriga — ketdi, boshiga (qaytarilgan) — joyiga tushdi; tushayotgan — aksincha.
    final landed = switch (s.kind) {
      _Kind.lift => back,
      _Kind.drop => done,
      _Kind.base || _Kind.fade => false,
    };
    setState(() => landed ? _land(s) : _remove(s));
  }

  /// [s] joyiga tushdi: ostidagilar olib tashlanadi, u — asos.
  void _land(_Sheet<T> s) {
    final i = _flying.indexOf(s);
    if (i < 0) return;
    final below = [_base, ..._flying.take(i)];
    _flying.removeRange(0, i + 1);
    for (final b in below) {
      _retire(b);
    }
    _retire(s);
    s
      ..kind = _Kind.base
      ..fold = kAlwaysDismissedAnimation
      ..fade = null
      ..reversed = false;
    _base = s;
  }

  void _remove(_Sheet<T> s) {
    _flying.remove(s);
    _retire(s);
  }

  /// Hamma uchayotgan varaq darhol o'z joyiga: kelayotgani tushadi, ketayotgani yo'qoladi.
  void _settleAll() {
    for (final s in List.of(_flying)) {
      if (!_flying.contains(s)) continue;
      if (s.coming) {
        _land(s);
      } else {
        _remove(s);
      }
    }
  }

  /// Uchayotganlar ko'p bo'lsa — eng eskisi darhol joyida.
  void _trim() {
    final cap = math.max(1, widget.maxInFlight);
    while (_flying.length > cap) {
      if (_flying.first.kind == _Kind.drop) {
        _land(_flying.first);
      } else {
        // Ko'tarilayotganlarning eng eskisi — eng tepadagisi.
        _remove(_flying.last);
      }
    }
  }

  /// Soat to'xtatiladi; kadrdan keyin bo'shatiladi (chizuvchi tinglovchisini olib tashlasin).
  void _retire(_Sheet<T> s) {
    final c = s.controller;
    final k = s.curved;
    s
      ..controller = null
      ..curved = null;
    if (c == null) return;
    c.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      k?.dispose();
      c.dispose();
    });
  }

  @override
  void dispose() {
    for (final s in [_base, ..._flying]) {
      s.curved?.dispose();
      s.controller?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final busy = _flying.isNotEmpty;
    return Stack(
      // Hamma varaq bir xil cheklov oladi; stopka o'lchami — varaq o'lchami.
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        for (final s in [_base, ..._flying])
          PageFlipLayer(
            key: s.key,
            fold: s.fold,
            fade: s.fade,
            depth: widget.depth,
            eye: widget.eye,
            shade: widget.shade,
            sheen: widget.sheen,
            borderRadius: widget.borderRadius,
            child: IgnorePointer(
              ignoring: !identical(s, _base) || (busy && widget.blockInputWhileFlipping),
              child: ExcludeSemantics(
                excluding: !identical(s, target),
                child: RepaintBoundary(child: s.child),
              ),
            ),
          ),
      ],
    );
  }
}

/// [PageFlip] ning bitta varag'i: [fold] bo'yicha tepa chet atrofida
/// perspektiva bilan buriladi (0 — tekis, 1 — ilmoqqa yetgan), qorayadi va
/// oxirida so'nadi; ostidagi varaqqa soya tashlaydi. [fade] — so'nish
/// ("Harakatni kamaytirish"). Animatsiyani o'zi tinglaydi — kadr sayin
/// qayta qurilmaydi, faqat qayta chiziladi. Testlar uchun ochiq.
class PageFlipLayer extends SingleChildRenderObjectWidget {
  const PageFlipLayer({
    super.key,
    required this.fold,
    this.fade,
    this.depth = PageFlip.defaultDepth,
    this.eye = PageFlip.defaultEye,
    this.shade = PageFlip.defaultShade,
    this.sheen = PageFlip.defaultSheen,
    this.borderRadius = BorderRadius.zero,
    super.child,
  });

  final Animation<double> fold;
  final Animation<double>? fade;
  final double depth;
  final double eye;
  final double shade;
  final double sheen;
  final BorderRadius borderRadius;

  /// Varaq shu buklanishdan keyin so'na boshlaydi (ilmoqqa yetganda — ko'rinmaydi).
  static const fadeFrom = 0.84;

  /// Varaqning ko'rinish matritsasi (mahalliy koordinatalarda): tepa chet
  /// atrofida `-fold·90°` burilish, ko'z — (o'rta, [eye]·balandlik).
  static Matrix4 transformFor(
    Size size,
    double fold, {
    double depth = PageFlip.defaultDepth,
    double eye = PageFlip.defaultEye,
  }) {
    final h = math.max(1.0, size.height);
    final ey = eye * h;
    return Matrix4.identity()
      ..translateByDouble(size.width / 2, ey, 0, 1)
      ..multiply(Matrix4.identity()..setEntry(3, 2, depth / h))
      ..translateByDouble(-size.width / 2, -ey, 0, 1)
      ..multiply(Matrix4.rotationX(-fold.clamp(0.0, 1.0) * math.pi / 2));
  }

  /// Pastki chetning ekrandagi balandligi (mahalliy y): 0 — tepada, balandlik — joyida.
  static double bottomEdgeFor(
    Size size,
    double fold, {
    double depth = PageFlip.defaultDepth,
    double eye = PageFlip.defaultEye,
  }) {
    final h = size.height;
    final theta = -fold.clamp(0.0, 1.0) * math.pi / 2;
    final ey = eye * h;
    final w = 1 + depth * math.sin(theta);
    return ey + (h * math.cos(theta) - ey) / w;
  }

  /// Pastki chetning eni (perspektivada kattalashadi).
  static double bottomWidthFor(Size size, double fold, {double depth = PageFlip.defaultDepth}) =>
      size.width / (1 + depth * math.sin(-fold.clamp(0.0, 1.0) * math.pi / 2));

  @override
  RenderPageFlipLayer createRenderObject(BuildContext context) => RenderPageFlipLayer(
    fold: fold,
    fade: fade,
    depth: depth,
    eye: eye,
    shade: shade,
    sheen: sheen,
    borderRadius: borderRadius,
  );

  @override
  void updateRenderObject(BuildContext context, RenderPageFlipLayer renderObject) {
    renderObject
      ..fold = fold
      ..fade = fade
      ..depth = depth
      ..eye = eye
      ..shade = shade
      ..sheen = sheen
      ..borderRadius = borderRadius;
  }
}

/// [PageFlipLayer] chizuvchisi.
class RenderPageFlipLayer extends RenderProxyBox {
  RenderPageFlipLayer({
    required this._fold,
    this._fade,
    required this._depth,
    required this._eye,
    required this._shade,
    required this._sheen,
    required BorderRadius borderRadius,
  }) : _radius = borderRadius;

  Animation<double> _fold;
  Animation<double> get fold => _fold;
  set fold(Animation<double> value) {
    if (identical(value, _fold)) return;
    if (attached) _fold.removeListener(markNeedsPaint);
    _fold = value;
    if (attached) value.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  Animation<double>? _fade;
  set fade(Animation<double>? value) {
    if (identical(value, _fade)) return;
    if (attached) _fade?.removeListener(markNeedsPaint);
    _fade = value;
    if (attached) value?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  double _depth;
  set depth(double v) {
    if (v == _depth) return;
    _depth = v;
    markNeedsPaint();
  }

  double _eye;
  set eye(double v) {
    if (v == _eye) return;
    _eye = v;
    markNeedsPaint();
  }

  double _shade;
  set shade(double v) {
    if (v == _shade) return;
    _shade = v;
    markNeedsPaint();
  }

  double _sheen;
  set sheen(double v) {
    if (v == _sheen) return;
    _sheen = v;
    markNeedsPaint();
  }

  BorderRadius _radius;
  set borderRadius(BorderRadius v) {
    if (v == _radius) return;
    _radius = v;
    markNeedsPaint();
  }

  final _opacityLayer = LayerHandle<OpacityLayer>();
  final _transformLayer = LayerHandle<TransformLayer>();

  double get _foldValue => _fold.value.clamp(0.0, 1.0);

  /// Joyida turgan va to'liq ko'rinadigan varaq (bosiladi, oddiy chiziladi).
  bool get _flat => _foldValue <= 0 && (_fade?.value ?? 1) >= 1;

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _fold.addListener(markNeedsPaint);
    _fade?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _fold.removeListener(markNeedsPaint);
    _fade?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _opacityLayer.layer = null;
    _transformLayer.layer = null;
    super.dispose();
  }

  Matrix4 _matrix(double f) => PageFlipLayer.transformFor(size, f, depth: _depth, eye: _eye);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      _flat && super.hitTest(result, position: position);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final f = _foldValue;
    if (f > 0) transform.multiply(_matrix(f));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    final f = _foldValue;
    final fade = (_fade?.value ?? 1.0).clamp(0.0, 1.0);
    if (f <= 0 && fade >= 1) {
      _opacityLayer.layer = null;
      _transformLayer.layer = null;
      context.paintChild(c, offset);
      return;
    }
    if (f > 0) _paintShadow(context.canvas, offset, f);
    final from = PageFlipLayer.fadeFrom;
    final alpha = fade * (f <= from ? 1.0 : (1 - (f - from) / (1 - from)).clamp(0.0, 1.0));
    if (alpha <= 0.002) {
      _opacityLayer.layer = null;
      _transformLayer.layer = null;
      return;
    }

    void sheet(PaintingContext ctx, Offset at) {
      if (f <= 0) {
        _transformLayer.layer = null;
        ctx.paintChild(c, at);
        return;
      }
      _transformLayer.layer = ctx.pushTransform(needsCompositing, at, _matrix(f), (inner, o) {
        inner.paintChild(c, o);
        _paintShade(inner.canvas, o, f);
      }, oldLayer: _transformLayer.layer);
    }

    if (alpha >= 0.998) {
      _opacityLayer.layer = null;
      sheet(context, offset);
    } else {
      _opacityLayer.layer = context.pushOpacity(offset, (alpha * 255).round(), sheet, oldLayer: _opacityLayer.layer);
    }
  }

  /// Aylanayotgan varaq ustida: bir tekis qorayish va pastki chetida yaltirash.
  void _paintShade(Canvas canvas, Offset offset, double f) {
    final rrect = _radius.toRRect(offset & size);
    final dark = _shade * Curves.easeIn.transform(f);
    if (dark > 0.004) canvas.drawRRect(rrect, Paint()..color = Colors.black.withValues(alpha: dark));
    final glint = _sheen * math.sin(math.pi * f);
    if (glint > 0.004) {
      final rect = offset & size;
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: glint),
            ],
            stops: const [0.55, 1],
          ).createShader(rect),
      );
    }
  }

  /// Ko'tarilgan varaqning ostidagi varaqqa tushgan soyasi (varaq shaklida
  /// kesiladi): varaq yaqin bo'lganda qisqa va quyuq, uzoqlashgan sari
  /// yoyiladi va so'nadi; tekis yotganda — yo'q.
  void _paintShadow(Canvas canvas, Offset offset, double f) {
    final a = 0.45 * math.pow(1 - f, 0.7) * math.min(1, f * 5);
    if (a <= 0.004) return;
    final h = size.height;
    final edge = PageFlipLayer.bottomEdgeFor(size, f, depth: _depth, eye: _eye).clamp(0.0, h);
    final end = math.min(h, edge + 18 + 60 * f);
    if (end - edge < 1) return;
    final band = Rect.fromLTRB(offset.dx, offset.dy + edge, offset.dx + size.width, offset.dy + end);
    canvas
      ..save()
      ..clipRRect(_radius.toRRect(offset & size))
      ..drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: a),
              Colors.black.withValues(alpha: 0),
            ],
          ).createShader(band),
      )
      ..restore();
  }
}
