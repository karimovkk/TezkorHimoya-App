import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/home/ui/page_cover.dart';

/// Bosh sahifa bannerlari (foydalanuvchi namunasi, 2026-11-15): "Tezkor
/// Navbatchi Advokat" kartasi o'rnida.
///
/// - Markazda bitta banner (3:1), chap va o'ngdan qo'shnilari biroz ko'rinib
///   turadi.
/// - Har [interval] da (5,2 s; foydalanuvchi talabi) keyingisiga sekin va silliq suriladi
///   ([slide], `easeInOutCubic`). Doim oldinga: oxirgisidan keyin yana
///   birinchisi (cheksiz aylana).
/// - To'xtaydi: barmoq tekkanda (hamma barmoq ko'tarilgach to'liq [interval]
///   dan keyin davom etadi), klaviatura fokusi bannerda bo'lsa, sahifa
///   ko'rinmasa (boshqa tab, ustida ekran, ro'yxatda ekrandan tashqarida),
///   ustida oyna, pastki oyna yoki yon menyu (ildiz navigatordagi ham —
///   [PageCover]; 2026-11-21: tanishtiruv oynasi ostida ham surilib turardi;
///   yopilgach to'liq [interval] dan keyin davom etadi), ilova fonda,
///   "Harakatni kamaytirish" (iOS va Android) yoki ekran o'quvchi
///   (VoiceOver/TalkBack) yoqilgan bo'lsa.
/// - Surilish paytida ham bosish ishlaydi (PageView harakat paytida
///   bolalariga bosishni o'tkazmaydi — bosish karusel darajasida ushlanadi).
/// - Silliqlik uchun rasmlar oldindan yechiladi (`ResizeImage` +
///   `precacheImage`) va har banner alohida qatlamda chiziladi.
///
/// Rasmlardagi yozuv o'zbekcha (foydalanuvchi bergan rasmlar); ekran
/// o'quvchi uchun har bannerning matni tarjimalarda.
class HomeBannerCarousel extends StatefulWidget {
  const HomeBannerCarousel({super.key, this.interval = defaultInterval});

  static const defaultInterval = Duration(milliseconds: 5200);

  /// Bitta surilish davomiyligi — sekin, silliq.
  static const slide = Duration(milliseconds: 900);
  static const curve = Curves.easeInOutCubic;

  /// Banner karusel kengligining shuncha qismini egallaydi — qolgani ikki
  /// yondagi qo'shnilarga.
  static const viewportFraction = 0.9;

  /// Bannerlar orasidagi masofa.
  static const gap = 10.0;

  /// Rasmlar nisbati (2170 × 725 ≈ 3 : 1).
  static const aspectRatio = 3.0;

  /// Keng ekranda (planshet) karusel shundan kengaymaydi — banner haddan
  /// tashqari baland bo'lib ketmasin.
  static const maxWidth = 600.0;

  /// Rasm fayllarining kengligi (`assets/images/banners/*.jpg`).
  static const sourceWidth = 1200;

  final Duration interval;

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

/// Bitta banner: rasm, ekran o'quvchi matni va bosilganda ochiladigan joy.
class _Banner {
  const _Banner(this.asset, this.label, this.open);

  final String asset;
  final String Function(AppLocalizations l) label;
  final void Function(BuildContext context) open;
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  static final _banners = [
    // "Ishonchli advokat va yuristlarni toping" — barcha mutaxassislar ro'yxati (Xizmatlar tabi
    // avval kategoriya yoki qidiruvda qolgan bo'lsa ham).
    _Banner(
      'assets/images/banners/lawyers.jpg',
      (l) => l.homeBannerLawyers,
      (c) => c.go(Routes.lawyersFiltered(view: 'all')),
    ),
    _Banner('assets/images/banners/ai.jpg', (l) => l.homeBannerAi, (c) => c.go(Routes.ai)),
  ];

  /// Cheksiz aylana: boshlanish sahifasi katta, oldinga ham, orqaga ham
  /// surish mumkin.
  static final _start = _banners.length * 1000;

  final _page = PageController(viewportFraction: HomeBannerCarousel.viewportFraction, initialPage: _start);
  late final AppLifecycleListener _life;
  late final PageCover _cover = PageCover(onChange: _onCover);
  ValueListenable<TickerModeData>? _ticker;
  Timer? _timer;

  /// Ekranda yechilgan o'lchamdagi rasmlar (bir xil provider — kesh tushadi).
  List<ImageProvider>? _images;
  int _decodeWidth = 0;

  /// Markazdagi sahifa (klaviatura fokusi faqat shunda). Surilish o'rtasida
  /// o'zgaradi — butun karusel emas, faqat fokus qobiqlari qayta quriladi.
  final _current = ValueNotifier<int>(_start);

  /// Avtomatik surilish boradigan sahifa (null — surilish yo'q).
  int? _target;

  /// Bannerga tekkan barmoqlar.
  final _pointers = <int>{};
  bool _focused = false;
  bool _shown = true;
  bool _foreground = true;
  bool _reduceMotion = false;
  bool _screenReader = false;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = s == AppLifecycleState.resumed;
        _sync();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotionOf(context);
    _screenReader = MediaQuery.accessibleNavigationOf(context);
    // Oyna kengligiga emas, faqat zichlikka bog'liq: oyna o'lchami o'zgarganda
    // (planshetda ikki ilova yonma-yon) rasmlar qayta yechilmaydi.
    final full =
        (HomeBannerCarousel.maxWidth * HomeBannerCarousel.viewportFraction * MediaQuery.devicePixelRatioOf(context))
            .round();
    final decode = full < HomeBannerCarousel.sourceWidth ? full : HomeBannerCarousel.sourceWidth;
    if (decode > 0 && decode != _decodeWidth) {
      _decodeWidth = decode;
      _images = [for (final b in _banners) ResizeImage.resizeIfNeeded(decode, null, AssetImage(b.asset))];
      for (final image in _images!) {
        unawaited(precacheImage(image, context));
      }
    }
    _listenTicker();
    _cover.attach(context);
    _sync();
  }

  @override
  void activate() {
    super.activate();
    _listenTicker();
    _sync();
  }

  @override
  void deactivate() {
    _stop();
    super.deactivate();
  }

  @override
  void dispose() {
    _stop();
    _ticker?.removeListener(_onTicker);
    _cover.dispose();
    _life.dispose();
    _page.dispose();
    _current.dispose();
    super.dispose();
  }

  /// Sahifa ko'rinishini kuzatish: tab almashganda va ustiga ekran
  /// ochilganda `TickerMode` o'zgaradi.
  void _listenTicker() {
    final next = TickerMode.getValuesNotifier(context);
    if (identical(next, _ticker)) return;
    _ticker?.removeListener(_onTicker);
    _ticker = next..addListener(_onTicker);
    _shown = next.value.enabled;
  }

  void _onTicker() {
    _shown = _ticker?.value.enabled ?? true;
    if (!_shown && _pointers.isEmpty && _page.hasClients && _page.position.isScrollingNotifier.value) {
      // Yashirin sahifada animatsiya soati to'xtaydi: surilish yarmida
      // qotib qolib, qaytganda bir kadrda sakrardi. Hozir (ko'rinmayotganda)
      // oxiriga yetkaziladi. Bildirish qurish paytida keladi — kadrdan keyin.
      final target = _target;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _shown || !_page.hasClients) return;
        _page.jumpToPage(target ?? (_page.page ?? _start.toDouble()).round());
      });
    }
    _sync();
  }

  bool get _running =>
      mounted &&
      _shown &&
      _foreground &&
      !_cover.covered &&
      _pointers.isEmpty &&
      !_focused &&
      !_reduceMotion &&
      !_screenReader;

  /// Ustiga oyna ochildi — to'xtaydi; yopildi — hisob boshidan (to'liq [HomeBannerCarousel.interval]).
  void _onCover() {
    _stop();
    _sync();
  }

  /// Taymerni holatga moslaydi: ishlashi kerak bo'lsa yoqadi, aks holda o'chiradi.
  void _sync() {
    if (!_running) return _stop();
    _timer ??= Timer.periodic(widget.interval, (_) => _advance());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Barmoq tekdi / ko'tarildi. Hammasi ko'tarilgach hisob boshidan:
  /// keyingi surilish to'liq [HomeBannerCarousel.interval] dan keyin.
  void _onPointer(PointerEvent e, {required bool down}) {
    if (down) {
      _pointers.add(e.pointer);
      _target = null;
    } else {
      _pointers.remove(e.pointer);
    }
    _stop();
    _sync();
  }

  void _onFocus(bool focused) {
    _focused = focused;
    _stop();
    _sync();
  }

  /// Banner tashqi ro'yxatda ko'rinib turibdimi (ro'yxat uni ekrandan
  /// tashqarida ham bir oz tirik saqlaydi — u yerda surilish behuda).
  bool get _visible {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return true;
    final viewport = RenderAbstractViewport.maybeOf(box);
    final scroll = Scrollable.maybeOf(context)?.position;
    if (viewport == null || scroll == null || !scroll.hasPixels || !scroll.hasViewportDimension) return true;
    final top = viewport.getOffsetToReveal(box, 0).offset - scroll.pixels;
    return top < scroll.viewportDimension && top + box.size.height > 0;
  }

  void _advance() {
    // Fokus ko'chmasdan ochilgan oyna ham shu yerda seziladi (u holda taymer to'xtaydi).
    _cover.check();
    if (!_running || !_page.hasClients || !_visible) return;
    // Foydalanuvchi surayotgan yoki oldingi surilish hali tugamagan bo'lsa — keyingi safar.
    if (_page.position.isScrollingNotifier.value) return;
    final target = (_page.page ?? _start.toDouble()).round() + 1;
    _target = target;
    unawaited(
      _page.animateToPage(target, duration: HomeBannerCarousel.slide, curve: HomeBannerCarousel.curve).whenComplete(() {
        if (_target == target) _target = null;
      }),
    );
  }

  /// Bosilgan joydagi bannerni ochadi. Surilish paytida PageView bolalariga
  /// bosishni o'tkazmaydi — shunda bosish shu yerga keladi; tinch holatda
  /// bannerning o'z `InkWell` i yutadi (bu chaqirilmaydi).
  void _openAt(BuildContext context, double dx, double width) {
    final page = _page.hasClients ? _page.page : null;
    if (page == null || width <= 0) return;
    final i = (page + (dx - width / 2) / (width * HomeBannerCarousel.viewportFraction)).round();
    _banners[i % _banners.length].open(context);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: HomeBannerCarousel.maxWidth),
        child: LayoutBuilder(builder: _carousel),
      ),
    );
  }

  Widget _carousel(BuildContext context, BoxConstraints c) {
    final l = AppLocalizations.of(context);
    final images = _images;
    final pageWidth = c.maxWidth * HomeBannerCarousel.viewportFraction;
    final height = (pageWidth - HomeBannerCarousel.gap) / HomeBannerCarousel.aspectRatio;
    return Semantics(
      container: true,
      label: l.homeBannersLabel,
      child: SizedBox(
        height: height,
        // Faqat yonlardan kesiladi: soya (tepa/past) qoladi, keng ekranda
        // qo'shni bannerlar karusel chegarasidan tashqarida chizilmaydi.
        child: ClipRect(
          clipper: const _SideClip(),
          child: Listener(
            onPointerDown: (e) => _onPointer(e, down: true),
            onPointerUp: (e) => _onPointer(e, down: false),
            onPointerCancel: (e) => _onPointer(e, down: false),
            child: GestureDetector(
              excludeFromSemantics: true,
              onTapUp: (d) => _openAt(context, d.localPosition.dx, c.maxWidth),
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onFocusChange: _onFocus,
                child: PageView.builder(
                  key: const PageStorageKey('homeBanners'),
                  controller: _page,
                  // Keyingi bannerlar oldindan quriladi (surilishda birinchi
                  // chizish kechikmasin). Ekran o'quvchi yoqilganda — yo'q:
                  // aks holda u cheksiz bannerlardan chiqa olmaydi (u holda
                  // o'zi surilish ham o'chiq).
                  allowImplicitScrolling: !_screenReader,
                  clipBehavior: Clip.none,
                  onPageChanged: (p) => _current.value = p,
                  itemBuilder: (context, i) {
                    final index = i % _banners.length;
                    final banner = _banners[index];
                    // Tab bilan faqat markazdagi bannerga o'tiladi (cheksiz
                    // ro'yxatda fokus qolib ketmasin).
                    return ValueListenableBuilder<int>(
                      valueListenable: _current,
                      builder: (_, current, child) => ExcludeFocus(excluding: i != current, child: child!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: HomeBannerCarousel.gap / 2),
                        child: RepaintBoundary(
                          child: _BannerTile(
                            image: images?[index] ?? AssetImage(banner.asset),
                            label: banner.label(l),
                            onTap: () => banner.open(context),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Faqat chap va o'ngdan kesadi (tepa va pastda soya uchun joy qoladi).
class _SideClip extends CustomClipper<Rect> {
  const _SideClip();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -24, size.width, size.height + 40);

  @override
  bool shouldReclip(_SideClip oldClipper) => false;
}

class _BannerTile extends StatelessWidget {
  const _BannerTile({required this.image, required this.label, required this.onTap});

  final ImageProvider image;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    // Ekran o'quvchi uchun bitta tugma: matn shu yerda, bosish amali
    // ichidagi `InkWell` dan qo'shiladi.
    return Semantics(
      button: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: dark
              ? null
              : [
                  BoxShadow(color: cs.primary.withValues(alpha: 0.10), blurRadius: 16, offset: const Offset(0, 6)),
                  BoxShadow(color: cs.shadow.withValues(alpha: 0.04), blurRadius: 3, offset: const Offset(0, 1)),
                ],
        ),
        child: Material(
          color: cs.surfaceContainerHigh,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink.image(
            image: image,
            fit: BoxFit.cover,
            child: InkWell(onTap: onTap),
          ),
        ),
      ),
    );
  }
}
