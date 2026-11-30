import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/running_light_painter.dart';
import 'package:tezkor_himoya_app/features/home/ui/page_cover.dart';

/// Bosh sahifadagi AI maydoni (foydalanuvchi namunasi, 2026-11-15): toza,
/// ixcham "kapsula" — faqat matn maydoni va ichida o'ngda bitta belgi.
/// Atrofida boshqa hech narsa yo'q (avvalgi sarlavha, tayyor savollar va
/// "Kimdan maslahat olish?" olib tashlangan).
///
/// - Yo'riqnoma — web'dagi "Vaziyatingizni oddiy so'zlar bilan yozing —
///   Tezkor Himoya tushunadi, …" matnining qisqartirilgan variantlaridan
///   maydonga bir qatorda to'liq sig'adigan eng uzuni ([HintFit], 2026-11-18).
/// - Bo'sh paytda o'ngda kulrang AI belgisi — bosilsa AI sahifasi ochiladi.
/// - Yozilganda belgi ko'k "yuborish"ga almashadi.
/// - Yuborilgach matn AI sahifasiga `?q=` bilan uzatiladi (u o'zi yuboradi),
///   maydon tozalanadi va klaviatura yopiladi.
/// - AI ekani bilinsin (foydalanuvchi talabi): chegara bo'ylab yaltiroq ko'k
///   yorug'lik yugurib yuradi — bir aylanadi ([lap]), qisqa dam oladi
///   ([rest]), yana aylanadi. Yorug'lik chegara chizig'i bo'ylab bir xil
///   tezlikda yuradi (`PathMetric`; aylanuvchi `SweepGradient` uzun kapsulada
///   o'rtada sekin, chetlarda tez yurardi), ortida so'nib boruvchi dum, ostida
///   yumshoq nur.
/// - Cheksiz emas (2026-11-21, unumdorlik: tinch bosh sahifa ~48 kadr/s
///   chizardi — telefon qizir, iOS'da shisha menyu silliqligi pasayardi):
///   sahifa ko'ringach [laps] marta aylanadi va dam oladi (kadr so'ralmaydi);
///   sahifa yana ko'ringanda (tab qaytdi, ustidagi oyna yoki sahifa yopildi,
///   ilova fondan qaytdi) — yana bitta. Yarim qolgan aylanish hisoblanmaydi.
///   Hisob sahifa (yo'l) bo'yicha saqlanadi (`PageStorage`): ro'yxat maydonni
///   uzoq surilganda o'chirib, qaytganda qayta qursa ham dam davom etadi.
/// - To'xtaydi: maydon fokusda (yozayotganda), ro'yxatda ekrandan tashqarida,
///   boshqa tab, ustida sahifa yoki oyna (ildiz navigatordagi ham —
///   [PageCover]), ilova fonda, "Harakatni kamaytirish" (iOS va Android).
class HomeAiInput extends StatefulWidget {
  const HomeAiInput({super.key});

  /// Bir qatorli holatdagi balandlik.
  static const height = 48.0;

  /// Uzun yo'riqnoma sig'ishi uchun kichrayishi mumkin bo'lgan eng kichik o'lcham (pt).
  static const minHintSize = HintFit.minSize;

  /// Yorug'likning bir aylanishi va aylanishlar orasidagi dam.
  static const lap = Duration(milliseconds: 2800);
  static const rest = Duration(milliseconds: 900);

  /// Sahifa ochilgach birinchi aylanishgacha (kirish animatsiyasi tugasin).
  static const firstDelay = Duration(milliseconds: 700);

  /// Sahifa ko'ringanda nechta aylanish; sahifa yana ko'ringanda — yana bitta.
  static const laps = 2;

  @override
  State<HomeAiInput> createState() => _HomeAiInputState();
}

class _HomeAiInputState extends State<HomeAiInput> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// Yorug'likning joriy aylanishi (0 → 1).
  late final AnimationController _light = AnimationController(vsync: this, duration: HomeAiInput.lap)
    ..addListener(_onLightFrame);

  /// Navbatdagi aylanishgacha kutish (aylanish boshidan [HomeAiInput.lap] +
  /// [HomeAiInput.rest] — ritm kadrlarga bog'liq emas). Taymer kadr ichida
  /// yaratilmaydi — faqat qurish, surish, fokus, sahifa holati va taymerning o'zidan.
  Timer? _next;
  ScrollPosition? _scroll;
  ValueListenable<TickerModeData>? _mode;
  late final PageCover _cover = PageCover(onChange: _syncPage);
  late final AppLifecycleListener _life;
  bool _reduceMotion = false;
  bool _foreground = true;

  /// Sahifa oxirgi marta ko'rinib turganmi ("yana ko'rindi"ni bilish uchun).
  bool _pageShown = true;

  /// Hali bitta ham aylanish boshlanmagan — birinchisi [HomeAiInput.firstDelay] dan keyin.
  bool _first = true;

  /// Qolgan aylanishlar (sahifa bo'yicha `PageStorage` da). Aylanish boshlanganda
  /// ayriladi; yarim qolsa — qaytariladi.
  int? _lapsLeft;
  static const _lapsKey = 'homeAiInput.lapsLeft';

  int get _left => _lapsLeft ?? HomeAiInput.laps;

  set _left(int v) {
    _lapsLeft = v;
    PageStorage.maybeOf(context)?.writeState(context, v, identifier: _lapsKey);
  }

  /// Yozilgan (hali yuborilmagan) savol sahifa pastga surilib qaytilganda
  /// yo'qolmasin: ro'yxat ekrandan uzoqlashgan elementni o'chiradi, fokus
  /// ketgach (`onTapOutside`) matn maydoni o'zini tirik saqlamaydi.
  @override
  bool get wantKeepAlive => _text.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    _text.addListener(updateKeepAlive);
    _life = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotionOf(context);
    _lapsLeft ??= PageStorage.maybeOf(context)?.readState(context, identifier: _lapsKey) as int?;
    final scroll = Scrollable.maybeOf(context)?.position;
    if (!identical(scroll, _scroll)) {
      _scroll?.removeListener(_syncLight);
      _scroll = scroll?..addListener(_syncLight);
    }
    final mode = TickerMode.getValuesNotifier(context);
    if (!identical(mode, _mode)) {
      _mode?.removeListener(_syncPage);
      _mode = mode..addListener(_syncPage);
    }
    _cover.attach(context);
    _syncPage();
  }

  @override
  void activate() {
    super.activate();
    _syncLight();
  }

  @override
  void deactivate() {
    _halt();
    super.deactivate();
  }

  @override
  void dispose() {
    _next?.cancel();
    _scroll?.removeListener(_syncLight);
    _mode?.removeListener(_syncPage);
    _cover.dispose();
    _life.dispose();
    _light.dispose();
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  /// Fokusda (yozayotganda) yorug'lik chalg'itmasin: o'chadi, fokus ketgach
  /// (aylanishlar qolgan bo'lsa) [HomeAiInput.rest] dan so'ng qaytadi.
  void _onFocus() {
    setState(() {});
    _syncLight();
  }

  /// Ilova fonga o'tdi yoki qaytdi. `inactive` (tizim oynasi, boshqaruv
  /// markazi) — sahifa hali ko'rinib turibdi.
  void _onLifecycle(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
    _syncPage();
  }

  /// Sahifa ko'rinib turibdi: tab faol, ustida boshqa sahifa yoki oyna yo'q, ilova oldinda.
  bool get _pageVisible => (_mode?.value.enabled ?? true) && !_cover.covered && _foreground;

  /// Sahifa holati o'zgardi: yana ko'rindi — yana bitta aylanish.
  void _syncPage() {
    if (!mounted) return;
    final shown = _pageVisible;
    if (shown && !_pageShown && _left < 1) _left = 1;
    _pageShown = shown;
    _syncLight();
  }

  /// Maydon tashqi ro'yxatda ko'rinib turibdimi (pastga surilganda yorug'lik
  /// behuda yonmasin). O'lchab bo'lmasa — ko'rinadi deb olinadi.
  bool get _visible {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return true;
    final viewport = RenderAbstractViewport.maybeOf(box);
    final scroll = _scroll;
    if (viewport == null || scroll == null || !scroll.hasPixels || !scroll.hasViewportDimension) return true;
    final top = viewport.getOffsetToReveal(box, 0).offset - scroll.pixels;
    return top < scroll.viewportDimension && top + box.size.height > 0;
  }

  bool get _shouldRun => mounted && !_reduceMotion && !_focus.hasFocus && _pageVisible && _visible && _left > 0;

  /// Yorug'likni holatga moslaydi: mumkin bo'lsa navbatdagi aylanishni
  /// rejalashtiradi (birinchisi [HomeAiInput.firstDelay], keyingilari
  /// [HomeAiInput.rest] dan so'ng), aks holda to'xtatadi va o'chiradi.
  void _syncLight() {
    if (!mounted) return;
    if (!_shouldRun) return _halt();
    if (_next != null || _light.isAnimating) return;
    _next = Timer(_first ? HomeAiInput.firstDelay : HomeAiInput.rest, _lap);
  }

  /// To'xtatadi; yarim qolgan aylanish o'chadi va hisoblanmaydi (keyin
  /// qaytadan to'liq aylanadi). Tinch holatda qiymat o'zgarmaydi — behuda kadr
  /// so'ralmaydi.
  void _halt() {
    _next?.cancel();
    _next = null;
    final v = _light.value;
    if (!_light.isAnimating && (v <= 0 || v >= 1)) return;
    if (v < 1) _left = _left + 1;
    _light.value = 0;
  }

  void _lap() {
    _next = null;
    if (!_shouldRun) return;
    _first = false;
    _left = _left - 1;
    _light.forward(from: 0);
    if (_left > 0) _next = Timer(HomeAiInput.lap + HomeAiInput.rest, _lap);
  }

  /// Aylanish paytida har kadrda: ustiga ildiz navigatorda oyna ochilsa —
  /// darhol to'xtaydi (fokus ko'chishini kutmaydi).
  void _onLightFrame() {
    if (_light.isAnimating) _cover.check();
  }

  void _send() {
    final v = _text.text.trim();
    _focus.unfocus();
    context.go(v.isEmpty ? Routes.ai : Routes.aiAsk(v));
    _text.clear();
  }

  /// Klaviaturaning "Yuborish"i: bo'sh maydonda faqat klaviaturani yopadi
  /// (tizim o'zi yopadi; bo'sh joylar tozalanadi) — AI sahifasi faqat
  /// belgidan ochiladi.
  void _submit(String v) => v.trim().isEmpty ? _text.clear() : _send();

  /// Maydon eni [width] da yo'riqnoma (2026-11-18, foydalanuvchi: web'dagi
  /// matn "qisqaroq qilib, maksimal sig'dirilsin"): variantlardan bir qatorga
  /// to'liq sig'adigan eng uzuni — avval odatiy o'lchamda, keyin
  /// [HomeAiInput.minHintSize] gacha kichraytirib ([HintFit]).
  static HintFit _hint(BuildContext context, AppLocalizations l, double width) {
    final theme = Theme.of(context);
    return HintFit.of(
      context,
      variants: HintFit.variants(l.homeAiHints),
      width: width - 20 - (HomeAiInput.height + 4),
      style: theme.textTheme.bodyLarge?.merge(theme.inputDecorationTheme.hintStyle),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final focused = _focus.hasFocus;
    final reduce = _reduceMotion;
    final radius = BorderRadius.circular(HomeAiInput.height / 2);
    const none = InputBorder.none;
    final button = SizedBox.square(
      dimension: HomeAiInput.height,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _text,
        builder: (context, value, _) {
          final typed = value.text.trim().isNotEmpty;
          return IconButton(
            tooltip: typed ? l.homeAiSend : l.homeAiOpen,
            onPressed: _send,
            icon: AnimatedSwitcher(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(scale: Tween(begin: 0.6, end: 1.0).animate(a), child: child),
              ),
              child: Icon(
                typed ? AppIcons.sendFill : AppIcons.ai,
                key: ValueKey(typed),
                size: 22,
                color: typed ? cs.primary : cs.onSurfaceVariant,
              ),
            ),
          );
        },
      ),
    );
    final field = AnimatedContainer(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: HomeAiInput.height),
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerHigh : cs.surface,
        borderRadius: radius,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      // Chegara ustidan chiziladi va joy egallamaydi: maydon va tugma to'liq
      // 48 pt (Android'ning 48 dp bosish talabi).
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: focused ? cs.primary.withValues(alpha: 0.6) : cs.outlineVariant.withValues(alpha: dark ? 1 : 0.7),
        ),
      ),
      child: Stack(
        children: [
          // Bir qatorga to'liq sig'adigan eng uzun yo'riqnoma (foydalanuvchi:
          // "sig'sa qo'y, sig'masa kerak emas"; kesilgan "…" yo'q).
          LayoutBuilder(
            builder: (context, c) {
              final hint = _hint(context, l, c.maxWidth);
              return TextField(
                controller: _text,
                focusNode: _focus,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: _submit,
                onTapOutside: (_) => _focus.unfocus(),
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: hint.text,
                  hintStyle: hint.style,
                  hintMaxLines: 1,
                  filled: false,
                  isDense: true,
                  border: none,
                  enabledBorder: none,
                  focusedBorder: none,
                  errorBorder: none,
                  focusedErrorBorder: none,
                  disabledBorder: none,
                  // Bir qatorda aynan [HomeAiInput.height]; o'ngda belgi uchun joy.
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(20, 12, HomeAiInput.height + 4, 12),
                ),
              );
            },
          ),
          // Belgi doim oxirgi qatorda (messenjerlardagidek): matn o'sganda o'rtaga siljimaydi.
          PositionedDirectional(end: 0, bottom: 0, child: button),
        ],
      ),
    );
    // Yorug'lik chegara ustidan chiziladi (o'zi alohida qatlamda — har kadrda
    // faqat u qayta chiziladi, matn maydoni emas).
    return CustomPaint(
      foregroundPainter: RunningLightPainter(
        progress: _light,
        color: cs.primary,
        core: Color.lerp(cs.primary, cs.onPrimary, 0.55)!,
        radius: HomeAiInput.height / 2,
      ),
      child: field,
    );
  }
}
