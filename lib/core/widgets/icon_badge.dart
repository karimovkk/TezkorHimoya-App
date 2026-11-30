import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/state_glyph.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/widgets/state_beat.dart';
import 'package:tezkor_himoya_app/core/widgets/state_icon_painter.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

/// Holat belgisi: bo'sh yoki xato holat, holat sahifasi va oyna belgisi.
///
/// Foydalanuvchi talabi (2026-11-19): ma'lumot yo'qligi sababli chiqadigan
/// belgi jonli bo'lsin va ma'nosiga mos qimirlasin (lupa nimanidir
/// qidirayotgandek yuradi); avvalgi och doira ichidagi ingichka belgi
/// yoqmadi. Endi:
///
/// - **Fonsiz**: doira ham, to'rtburchak ham yo'q — ilovaning o'z qalin bir
///   rangli belgisi ([StateGlyphs]: `assets/images/glyphs/…` yoki kod bilan
///   chizilgan lupa, "×"/"✓" doira, soat, kalit), joyning ~70 % ini
///   egallaydi; qolgan chet — bezaklar (uchqun, tovush yoylari…) uchun.
/// - **Harakat** ([StateMotion]) belgining ma'nosidan tanlanadi; [motion]
///   bilan almashtirish mumkin (ma'noga zid bo'lsa: masalan, tasdiqlanmagan
///   holatdagi "✓" — `float`). Paydo bo'lganda yumshoq kattalashib chiqadi,
///   so'ng bir aylanish harakat qiladi va keyin umumiy "urish" bilan
///   takrorlaydi ([StateBeat], 3,6 s). Dam paytida kadr so'ralmaydi.
/// - **Ko'rinmasa yoki o'rinsiz bo'lsa — kutadi**: boshqa tab yoki ustida
///   sahifa (`TickerMode`), ilova fonda — to'xtaydi; ro'yxatda ekrandan
///   tashqarida, ustida oyna/pastki oyna, shu sahifadagi matn maydoniga
///   yozilayotganda (lupadan boshqasi) — navbatni o'tkazib yuboradi va to'siq
///   ketgach (surish to'xtaganda, yozish tugaganda) darhol harakat qiladi.
/// - "Harakatni kamaytirish" (yoki [animate] = false): tinch belgi —
///   paydo bo'lish, bezak va taymer yo'q.
///
/// Rang — [color] (standart `primary`); bezaklar ham shu rangda.
class IconBadge extends StatefulWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color,
    this.size = 72,
    this.animate = true,
    this.motion,
    this.popIn = true,
    this.debugPhase,
  });

  final IconData icon;

  /// Belgi va bezaklar rangi. Standart: `primary`.
  final Color? color;

  /// Joy o'lchami (kvadrat); belgi uning [glyphFraction] qismi.
  final double size;

  /// false — tinch belgi (paydo bo'lish va harakatsiz).
  final bool animate;

  /// Jadvaldagi harakat o'rniga boshqasi.
  final StateMotion? motion;

  /// false — belgi allaqachon ko'rinib turibdi (`SuccessBadge` "✓" ni chizib
  /// bo'lgach shu belgiga o'tadi): paydo bo'lish yo'q, birinchi harakat —
  /// navbatdagi umumiy "urish"da.
  final bool popIn;

  /// Faqat testlar va ko'rinish (`test_preview/`) uchun: harakatning aynan
  /// shu lahzasi (0..1) — taymersiz, paydo bo'lishsiz.
  final double? debugPhase;

  /// Faqat testlar va ko'rinish uchun: hamma belgilar ([debugPhase]
  /// berilmaganlari ham) shu lahzada chiziladi — haqiqiy ekranlarni aniq bir
  /// kadrda rasmga olish. Ilovada doim null.
  static double? debugPhaseOverride;

  /// Belgi joyning qancha qismini egallaydi.
  static const glyphFraction = 0.7;

  /// Paydo bo'lish davomiyligi.
  static const introDuration = Duration(milliseconds: 650);

  /// Paydo bo'lgandan keyin birinchi harakatgacha (yashirin tabdan qaytganda,
  /// ro'yxat surilib to'xtaganda, yozish tugaganda ham) kutish.
  static const firstDelay = Duration(milliseconds: 250);

  /// Bir harakat tugagach, keyingisigacha kamida shuncha dam.
  static const minRest = Duration(seconds: 1);

  /// Joy chetidagi shaffof hoshiya (belgi joyning [glyphFraction] qismi):
  /// ostidagi matngacha ko'rinadigan oraliq = berilgan oraliq + shu hoshiya.
  static double inset(double size) => size * (1 - glyphFraction) / 2;

  /// [size] li belgi ostidan sarlavhagacha qo'yiladigan oraliq: belgining
  /// o'zidan ko'rinadigan oraliq [visual] bo'lsin (`EmptyView` dagi kabi ~22 pt).
  static double gapBelow(double size, [double visual = 22]) => math.max(6, visual - inset(size));

  @override
  State<IconBadge> createState() => _IconBadgeState();
}

class _IconBadgeState extends State<IconBadge> with TickerProviderStateMixin {
  late StateGlyph _glyph = StateGlyphs.of(widget.icon, motion: widget.motion);
  late final AnimationController _intro = AnimationController(vsync: this, duration: IconBadge.introDuration)
    ..addStatusListener(_onIntro);
  late final AnimationController _act = AnimationController(vsync: this, duration: _glyph.motion.active)
    ..addStatusListener(_onAct);
  final _turns = ValueNotifier<int>(0);

  ImageStream? _stream;
  ImageInfo? _image;
  late final _imageListener = ImageStreamListener(_onImage, onError: (_, _) {});

  ValueListenable<TickerModeData>? _mode;

  /// Eng yaqin ro'yxat surilyaptimi: to'xtaganda kutilgan harakat boshlanadi.
  ValueListenable<bool>? _scrolling;

  /// O'z sahifasi va uni ichiga olgan sahifalar (ichma-ich navigatorlar —
  /// qobiq tablari): birortasining ustida oyna bo'lsa, harakat kutadi.
  List<ModalRoute<Object?>> _routes = const [];

  /// Birinchi (yoki kutilgan) harakatgacha kutish.
  Timer? _kick;

  /// Harakatdan keyingi eng qisqa dam.
  Timer? _rest;
  bool _started = false;
  bool _reduce = false;
  bool _joined = false;
  bool _rested = true;

  /// Navbat o'tkazib yuborildi (ekrandan tashqarida, yozilmoqda, ustida
  /// oyna) — to'siq ketgach harakat qiladi.
  bool _pending = false;

  /// [IconBadge.popIn] = false: birinchi harakat navbatdagi urishda.
  late bool _skipFirst = !widget.popIn;

  double? get _phase => widget.debugPhase ?? IconBadge.debugPhaseOverride;
  bool get _frozen => _phase != null;
  bool get _still => !widget.animate || _reduce;
  bool get _shown => _mode?.value.enabled ?? true;

  /// Takrorlanuvchi harakat mumkinmi.
  bool get _canLoop => mounted && !_still && !_frozen && _shown && _intro.isCompleted;

  /// Hozir harakat boshlansa ko'rinadimi va o'rinlimi.
  bool get _mayPlay => _onScreen && _routesCurrent && !_typing;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);
    _listenMode();
    _listenScroll();
    _routes = _routeChain();
    _resolveImage();
    if (!_started) {
      _started = true;
      if (_still || _frozen || !widget.popIn) {
        _intro.value = 1;
      } else {
        _intro.forward();
        // Ro'yxatning ko'rinmas qismida qurilgan belgi: paydo bo'lishi
        // ko'rinmay o'tib ketmasin — darhol tayyor turadi, ko'ringach harakat qiladi.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _intro.isAnimating && !_onScreen) _intro.value = 1;
        });
      }
    } else if (_still && !_intro.isCompleted) {
      _intro.value = 1;
    }
    _sync();
  }

  @override
  void didUpdateWidget(IconBadge old) {
    super.didUpdateWidget(old);
    if (old.icon != widget.icon || old.motion != widget.motion) {
      final next = StateGlyphs.of(widget.icon, motion: widget.motion);
      if (next != _glyph) {
        _glyph = next;
        _halt();
        _act.duration = next.motion.active;
        _turns.value = 0;
        _resolveImage();
        // Holat almashdi (masalan, "kutilmoqda" → "qabul qilindi"): yangi
        // belgi ham yumshoq paydo bo'ladi.
        if (!_still && !_frozen) _intro.forward(from: 0);
      }
    }
    if (_still && !_intro.isCompleted) _intro.value = 1;
    _sync();
  }

  @override
  void activate() {
    super.activate();
    _listenMode();
    // Ko'chirilgan (GlobalKey) belgi to'xtagan joyidan davom etadi — tinch
    // holatga sakramaydi.
    if (_canLoop && _act.value > 0 && !_act.isAnimating) {
      _act.forward();
      return;
    }
    _sync();
  }

  @override
  void deactivate() {
    _halt(reset: false);
    super.deactivate();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocus);
    _halt(reset: false);
    _mode?.removeListener(_sync);
    _scrolling?.removeListener(_onScroll);
    _stopImage();
    _intro.dispose();
    _act.dispose();
    _turns.dispose();
    super.dispose();
  }

  /// Ko'rinishni kuzatish: tab almashganda va ustiga ekran ochilganda
  /// `TickerMode` o'zgaradi.
  void _listenMode() {
    final next = TickerMode.getValuesNotifier(context);
    if (identical(next, _mode)) return;
    _mode?.removeListener(_sync);
    _mode = next..addListener(_sync);
  }

  void _listenScroll() {
    final next = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (identical(next, _scrolling)) return;
    _scrolling?.removeListener(_onScroll);
    _scrolling = next?..addListener(_onScroll);
  }

  /// O'z sahifasi, so'ng uning navigatorini ichiga olgan sahifa va h.k.
  List<ModalRoute<Object?>> _routeChain() {
    final chain = <ModalRoute<Object?>>[];
    var route = ModalRoute.of(context);
    while (route != null && chain.length < 6) {
      chain.add(route);
      final navigator = route.navigator;
      if (navigator == null || !navigator.mounted) break;
      route = ModalRoute.of(navigator.context);
    }
    return chain;
  }

  /// Hech bir sahifa ustida oyna (dialog, pastki oyna) yoki boshqa sahifa yo'q.
  bool get _routesCurrent {
    for (final route in _routes) {
      if (!route.isCurrent) return false;
    }
    return true;
  }

  /// Shu sahifadagi matn maydoniga yozilmoqda: bezak harakati chalg'itmasin
  /// (bosh sahifadagi AI maydonidagi qoida). Lupa bundan mustasno — qidiruv
  /// maydoniga yozilayotganda "qidirayotgani" aynan o'rinli.
  bool get _typing {
    if (_glyph.motion == StateMotion.search) return false;
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (focus == null || ctx == null || !ctx.mounted) return false;
    if (ctx.findAncestorStateOfType<EditableTextState>() == null) return false;
    // Maydon shu belgi turgan sahifa (oyna) ichidami — boshqa sahifadagi yozish
    // bu belgini to'xtatmaydi.
    return focus.ancestors.contains(FocusScope.of(context, createDependency: false));
  }

  /// Holatga moslaydi: mumkin bo'lsa birinchi harakatni rejalashtiradi,
  /// aks holda hammasini to'xtatadi.
  void _sync() {
    if (!_canLoop) return _halt();
    if (_joined || _kick != null || _act.isAnimating) return _resume();
    _kick = Timer(IconBadge.firstDelay, _first);
  }

  void _halt({bool reset = true}) {
    _kick?.cancel();
    _kick = null;
    _rest?.cancel();
    _rest = null;
    _rested = true;
    _pending = false;
    _leave();
    if (_act.isAnimating) _act.stop();
    if (reset && _act.value != 0) _act.value = 0;
  }

  /// Birinchi harakat (paydo bo'lgandan yoki yashirin tabdan qaytgandan
  /// keyin), so'ng umumiy urishga qo'shiladi.
  void _first() {
    _kick = null;
    if (!_canLoop) return;
    if (_skipFirst) {
      _skipFirst = false;
      return _join();
    }
    _tryPlay();
    // O'tkazib yuborildi (ekrandan tashqarida, yozilmoqda, ustida oyna) —
    // urishga a'zo bo'lib kutadi.
    if (!_act.isAnimating) _join();
  }

  void _onIntro(AnimationStatus status) {
    if (status == AnimationStatus.completed) _sync();
  }

  void _onAct(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_glyph.motion.carriesOver) _turns.value++;
    _act.value = 0;
    _rested = false;
    _rest?.cancel();
    _rest = Timer(IconBadge.minRest, () {
      _rest = null;
      _rested = true;
    });
    if (_canLoop) _join();
  }

  /// Umumiy urish: dam yetarli bo'lsa — navbatdagi harakat.
  void _onBeat() {
    if (_rested) _tryPlay();
  }

  void _tryPlay() {
    if (!_canLoop || _act.isAnimating) return;
    if (!_mayPlay) {
      _pending = true;
      return;
    }
    _pending = false;
    _act.forward(from: 0);
  }

  /// O'tkazib yuborilgan navbat: to'siq ketdi (surish to'xtadi, yozish
  /// tugadi, oyna yopildi) — keyingi urishni kutmay, biroz o'tib harakat qiladi.
  void _resume() {
    if (!_pending || _kick != null || !_canLoop || _act.isAnimating || !_mayPlay) return;
    _kick = Timer(IconBadge.firstDelay, () {
      _kick = null;
      _tryPlay();
    });
  }

  void _onFocus() {
    if (!mounted || !_pending) return;
    if (!_typing) _resume();
  }

  void _onScroll() {
    if (mounted && !(_scrolling?.value ?? false)) _resume();
  }

  void _join() {
    if (_joined) return;
    _joined = true;
    StateBeat.instance.join(_onBeat);
  }

  void _leave() {
    if (!_joined) return;
    _joined = false;
    StateBeat.instance.leave(_onBeat);
  }

  /// Ro'yxat ichida bo'lsa — ekranda ko'rinib turibdimi (pastga surilib
  /// ketgan belgi behuda harakatlanmasin).
  bool get _onScreen {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is! RenderBox) return true;
    final port = viewport as RenderBox;
    if (!port.hasSize) return true;
    final rect = MatrixUtils.transformRect(box.getTransformTo(port), Offset.zero & box.size);
    return rect.overlaps(Offset.zero & port.size);
  }

  void _resolveImage() {
    final path = _glyph.asset;
    if (path == null) return _stopImage();
    final stream = AssetImage(path).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stopImage();
    _stream = stream..addListener(_imageListener);
  }

  void _stopImage() {
    _stream?.removeListener(_imageListener);
    _stream = null;
    final old = _image;
    _image = null;
    old?.dispose();
  }

  void _onImage(ImageInfo info, bool synchronousCall) {
    if (!mounted) return info.dispose();
    final old = _image;
    setState(() => _image = info);
    old?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    final phase = _phase;
    return Semantics(
      excludeSemantics: true,
      // Ota vidjet kenglikni majburlasa ham (masalan, `AlertDialog.icon`)
      // chizish joyi kvadrat va o'rtada: bezaklar belgi yonida qoladi.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: widget.size,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: StateIconPainter(
                glyph: _glyph,
                color: color,
                intro: phase != null ? kAlwaysCompleteAnimation : _intro,
                active: phase != null ? AlwaysStoppedAnimation(phase) : _act,
                turns: _turns,
                image: _image?.image,
                still: _still && phase == null,
                fraction: IconBadge.glyphFraction,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
