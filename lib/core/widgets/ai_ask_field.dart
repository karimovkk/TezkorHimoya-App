import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/running_light_painter.dart';

/// AI'ga savol maydoni — mijoz bosh sahifasidagi AI maydoni (`HomeAiInput`,
/// 2026-11-15/18/21) bilan bir xil ko'rinish va xatti-harakat, faqat
/// yo'riqnoma va amallar tashqaridan beriladi (2026-11-21, egasi: advokat va
/// yurist bosh sahifasida "mijoz rolidagi AI input, faqat placeholderi
/// o'zgargan"). TH AI sahifasining yozish maydoni ham shu.
///
/// - Toza, ixcham "kapsula" (48 pt): matn va ichida o'ngda bitta belgi.
/// - Yo'riqnoma — [hints] variantlaridan maydonga bir qatorda **to'liq**
///   sig'adigan eng uzuni ([HintFit]; "…" bilan kesilmaydi; juda katta
///   matnda eng qisqasi ham sig'masa — o'raladi).
/// - Belgi: bo'sh paytda kulrang AI belgisi ([onOpen] berilsa — bosilsa AI
///   sahifasi ochiladi; berilmasa — nofaol "yuborish"), yozilganda ko'k
///   "yuborish" ([onSubmit] — trim qilingan savol, keyin maydon tozalanadi),
///   javob kutilayotganda ([busy]) — "to'xtatish" ([onStop]) yoki nofaol.
/// - Klaviaturaning "Yuborish"i bo'sh maydonda faqat klaviaturani yopadi.
/// - AI ekani bilinsin: chegara bo'ylab ko'k yorug'lik yuguradi — sahifa
///   ko'ringach [laps] marta aylanadi va dam oladi (kadr so'ralmaydi); sahifa
///   yana ko'ringanda (tab qaytdi, ustidagi oyna yoki sahifa yopildi, ilova
///   fondan qaytdi) — yana bitta. Yarim qolgan aylanish hisoblanmaydi. Hisob
///   sahifa bo'yicha (`PageStorage`) — ro'yxat maydonni qayta qursa ham dam
///   davom etadi.
/// - To'xtaydi: maydon fokusda (yozayotganda), ro'yxatda ekrandan tashqarida,
///   boshqa tab, ustida sahifa yoki oyna (ildiz navigatordagi ham), ilova
///   fonda, "Harakatni kamaytirish" (iOS `reduceMotion`, Android
///   `disableAnimations`).
///
/// Mijoz maydoni (`features/home`) keyinchalik shu vidjetga o'tishi mumkin.
class AiAskField extends StatefulWidget {
  const AiAskField({
    super.key,
    required this.hints,
    required this.onSubmit,
    this.onOpen,
    this.controller,
    this.busy = false,
    this.onStop,
    this.sendTooltip,
    this.openTooltip,
    this.stopTooltip,
    this.maxLength = 4000,
    this.maxLines = 4,
    this.unfocusOnSubmit = true,
  });

  /// Yo'riqnoma variantlari — uzunidan qisqasiga (`HintFit.variants(l.…)`).
  final List<String> hints;

  /// Yozilgan savol (trim qilingan, bo'sh emas).
  final ValueChanged<String> onSubmit;

  /// Maydon bo'sh paytda belgi bosilsa (masalan, AI sahifasini ochish).
  /// null — bo'sh maydonda belgi nofaol "yuborish".
  final VoidCallback? onOpen;

  /// Tashqi matn boshqaruvchisi (masalan, to'xtatilgan savolni qaytarish uchun).
  final TextEditingController? controller;

  /// Javob kutilmoqda: yuborib bo'lmaydi; [onStop] berilsa — "to'xtatish".
  final bool busy;
  final VoidCallback? onStop;

  /// Belgi yorliqlari (ekran o'quvchi va uzoq bosish): standart —
  /// "Yuborish", "Ochish", "Bekor qilish".
  final String? sendTooltip;
  final String? openTooltip;
  final String? stopTooltip;

  /// Savolning eng ko'p uzunligi (web: 4000 belgi).
  final int maxLength;
  final int maxLines;

  /// Yuborilgach klaviatura yopilsinmi (bosh sahifada — ha; suhbat sahifasida
  /// keyingi savol uchun ochiq qolishi mumkin).
  final bool unfocusOnSubmit;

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

  /// Matnning boshidagi va oxiridagi (belgi turgan) joy — yo'riqnoma kengligi uchun.
  static const _endInset = height + 4;
  static const _startInset = 20.0;

  /// Maydon eni [width] da ko'rsatiladigan yo'riqnoma ([HintFit]).
  static HintFit hintFor(BuildContext context, List<String> hints, double width) {
    final theme = Theme.of(context);
    return HintFit.of(context, variants: hints, width: width - _startInset - _endInset, style: _hintStyle(theme));
  }

  static TextStyle? _hintStyle(ThemeData theme) =>
      theme.textTheme.bodyLarge?.merge(theme.inputDecorationTheme.hintStyle);

  /// Tanlangan yo'riqnoma bir qatorga to'liq sig'adimi. Juda katta matnda
  /// (×2) eng qisqasi ham sig'masa — "…" bilan kesilmasin, o'raladi.
  static bool _oneLine(BuildContext context, HintFit hint, double width) {
    final room = width - _startInset - _endInset;
    if (room <= 0) return false;
    final painter = TextPainter(
      text: TextSpan(text: hint.text, style: hint.style ?? _hintStyle(Theme.of(context))),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout(maxWidth: room);
    final ok = !painter.didExceedMaxLines;
    painter.dispose();
    return ok;
  }

  @override
  State<AiAskField> createState() => _AiAskFieldState();
}

enum _Action { send, open, stop, idle }

class _AiAskFieldState extends State<AiAskField> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  TextEditingController? _own;
  TextEditingController get _text => widget.controller ?? (_own ??= TextEditingController());
  final _focus = FocusNode();

  /// Yorug'likning joriy aylanishi (0 → 1).
  late final AnimationController _light = AnimationController(vsync: this, duration: AiAskField.lap)
    ..addListener(_onLightFrame);

  /// Navbatdagi aylanishgacha kutish (aylanish boshidan [AiAskField.lap] +
  /// [AiAskField.rest] — ritm kadrlarga bog'liq emas). Taymer kadr ichida
  /// yaratilmaydi — faqat qurish, surish, fokus, sahifa holati va taymerning o'zidan.
  Timer? _next;
  ScrollPosition? _scroll;
  ValueListenable<TickerModeData>? _mode;
  late final _RouteCover _cover = _RouteCover(onChange: _syncPage);
  late final AppLifecycleListener _life;
  bool _reduceMotion = false;
  bool _foreground = true;

  /// Sahifa oxirgi marta ko'rinib turganmi ("yana ko'rindi"ni bilish uchun).
  bool _pageShown = true;

  /// Hali bitta ham aylanish boshlanmagan — birinchisi [AiAskField.firstDelay] dan keyin.
  bool _first = true;

  /// Qolgan aylanishlar (sahifa bo'yicha `PageStorage` da). Aylanish boshlanganda
  /// ayriladi; yarim qolsa — qaytariladi.
  int? _lapsLeft;
  static const _lapsKey = 'aiAskField.lapsLeft';

  int get _left => _lapsLeft ?? AiAskField.laps;

  set _left(int v) {
    _lapsLeft = v;
    PageStorage.maybeOf(context)?.writeState(context, v, identifier: _lapsKey);
  }

  /// Yozilgan (hali yuborilmagan) savol ro'yxat surilib qaytilganda yo'qolmasin.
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
  void didUpdateWidget(AiAskField old) {
    super.didUpdateWidget(old);
    if (!identical(old.controller, widget.controller)) {
      (old.controller ?? _own)?.removeListener(updateKeepAlive);
      _text.addListener(updateKeepAlive);
    }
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
    _text.removeListener(updateKeepAlive);
    _own?.dispose();
    super.dispose();
  }

  /// Fokusda (yozayotganda) yorug'lik chalg'itmasin: o'chadi, fokus ketgach
  /// (aylanishlar qolgan bo'lsa) [AiAskField.rest] dan so'ng qaytadi.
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

  /// Maydon tashqi ro'yxatda ko'rinib turibdimi. O'lchab bo'lmasa — ko'rinadi deb olinadi.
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
  /// rejalashtiradi, aks holda to'xtatadi va o'chiradi.
  void _syncLight() {
    if (!mounted) return;
    if (!_shouldRun) return _halt();
    if (_next != null || _light.isAnimating) return;
    _next = Timer(_first ? AiAskField.firstDelay : AiAskField.rest, _lap);
  }

  /// To'xtatadi; yarim qolgan aylanish o'chadi va hisoblanmaydi. Tinch holatda
  /// qiymat o'zgarmaydi — behuda kadr so'ralmaydi.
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
    if (_left > 0) _next = Timer(AiAskField.lap + AiAskField.rest, _lap);
  }

  /// Aylanish paytida har kadrda: ustiga ildiz navigatorda oyna ochilsa —
  /// darhol to'xtaydi (fokus ko'chishini kutmaydi).
  void _onLightFrame() {
    if (_light.isAnimating) _cover.check();
  }

  _Action _actionFor(bool typed) {
    if (widget.busy) return widget.onStop != null ? _Action.stop : _Action.idle;
    if (typed) return _Action.send;
    return widget.onOpen != null ? _Action.open : _Action.idle;
  }

  /// Belgi bosildi: yozilgan savol yuboriladi; bo'sh maydonda — [AiAskField.onOpen].
  void _send() {
    if (widget.busy) {
      widget.onStop?.call();
      return;
    }
    final v = _text.text.trim();
    if (v.isEmpty) {
      final open = widget.onOpen;
      if (open == null) return;
      _focus.unfocus();
      open();
      _text.clear();
      return;
    }
    if (widget.unfocusOnSubmit) _focus.unfocus();
    widget.onSubmit(v);
    _text.clear();
  }

  /// Klaviaturaning "Yuborish"i: bo'sh maydonda faqat klaviaturani yopadi
  /// (bo'sh joylar tozalanadi); javob kutilayotganda — hech narsa.
  void _submit(String v) {
    if (widget.busy) return;
    if (v.trim().isEmpty) {
      _text.clear();
      return;
    }
    _send();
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
    final radius = BorderRadius.circular(AiAskField.height / 2);
    const none = InputBorder.none;
    final button = SizedBox.square(
      dimension: AiAskField.height,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _text,
        builder: (context, value, _) {
          final action = _actionFor(value.text.trim().isNotEmpty);
          final (icon, color, tooltip) = switch (action) {
            _Action.send => (AppIcons.sendFill, cs.primary, widget.sendTooltip ?? l.commonSend),
            _Action.open => (AppIcons.ai, cs.onSurfaceVariant, widget.openTooltip ?? l.commonOpen),
            _Action.stop => (AppIcons.stopFill, cs.primary, widget.stopTooltip ?? l.commonCancel),
            _Action.idle => (
              AppIcons.sendFill,
              cs.onSurfaceVariant.withValues(alpha: 0.45),
              widget.sendTooltip ?? l.commonSend,
            ),
          };
          return IconButton(
            tooltip: tooltip,
            onPressed: action == _Action.idle ? null : _send,
            icon: AnimatedSwitcher(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(scale: Tween(begin: 0.6, end: 1.0).animate(a), child: child),
              ),
              child: Icon(icon, key: ValueKey(action), size: 22, color: color),
            ),
          );
        },
      ),
    );
    final field = AnimatedContainer(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: AiAskField.height),
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerHigh : cs.surface,
        borderRadius: radius,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      // Chegara ustidan chiziladi va joy egallamaydi: maydon va tugma to'liq 48 pt.
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: focused ? cs.primary.withValues(alpha: 0.6) : cs.outlineVariant.withValues(alpha: dark ? 1 : 0.7),
        ),
      ),
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final hint = AiAskField.hintFor(context, widget.hints, c.maxWidth);
              final oneLine = AiAskField._oneLine(context, hint, c.maxWidth);
              return TextField(
                controller: _text,
                focusNode: _focus,
                minLines: 1,
                maxLines: widget.maxLines,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
                onSubmitted: _submit,
                onTapOutside: (_) => _focus.unfocus(),
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: hint.text,
                  hintStyle: hint.style,
                  hintMaxLines: oneLine ? 1 : 3,
                  filled: false,
                  isDense: true,
                  border: none,
                  enabledBorder: none,
                  focusedBorder: none,
                  errorBorder: none,
                  focusedErrorBorder: none,
                  disabledBorder: none,
                  // Bir qatorda aynan [AiAskField.height]; o'ngda belgi uchun joy.
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(
                    AiAskField._startInset,
                    12,
                    AiAskField._endInset,
                    12,
                  ),
                ),
              );
            },
          ),
          // Belgi doim oxirgi qatorda (messenjerlardagidek): matn o'sganda o'rtaga siljimaydi.
          PositionedDirectional(end: 0, bottom: 0, child: button),
        ],
      ),
    );
    // Yorug'lik chegara ustidan chiziladi (alohida qatlamda — har kadrda faqat u).
    return CustomPaint(
      foregroundPainter: RunningLightPainter(
        progress: _light,
        color: cs.primary,
        core: Color.lerp(cs.primary, cs.onPrimary, 0.55)!,
        radius: AiAskField.height / 2,
      ),
      child: field,
    );
  }
}

/// Maydon turgan sahifa ustida boshqa sahifa yoki oyna (dialog, pastki oyna,
/// yon menyu) bormi — yorug'lik shu paytda to'xtaydi. `TickerMode` faqat
/// to'liq yopuvchi sahifa ostida o'chadi; oyna ostida sahifa chizilib turadi.
/// Sahifa qobiq tabida (ichma-ich navigator), oynalar esa ildiz navigatorda
/// ochilishi mumkin — shuning uchun o'z sahifasi va uni ichiga olgan sahifalar
/// birga tekshiriladi. Kuzatuv: fokus ko'chishi (`FocusManager`), `TickerMode`
/// va ustida oyna turganda har [poll] da bitta tekshiruv (kadr so'ralmaydi).
///
/// (Mijoz bosh sahifasidagi `PageCover` ning core nusxasi — `features/home` ni
/// core import qila olmaydi.)
class _RouteCover {
  _RouteCover({required this.onChange});

  final VoidCallback onChange;

  static const poll = Duration(seconds: 1);

  List<ModalRoute<Object?>> _chain = const [];
  ValueListenable<TickerModeData>? _mode;
  bool _covered = false;
  bool _listening = false;
  Timer? _timer;

  bool get covered => _covered;

  void attach(BuildContext context) {
    _chain = _routeChain(context);
    if (!_listening) {
      _listening = true;
      FocusManager.instance.addListener(check);
    }
    final mode = TickerMode.getValuesNotifier(context);
    if (!identical(mode, _mode)) {
      _mode?.removeListener(check);
      _mode = mode..addListener(check);
    }
    _apply(_compute(), notify: false);
  }

  void check() {
    if (_listening) _apply(_compute(), notify: true);
  }

  void dispose() {
    if (_listening) FocusManager.instance.removeListener(check);
    _listening = false;
    _mode?.removeListener(check);
    _mode = null;
    _timer?.cancel();
    _timer = null;
    _chain = const [];
  }

  bool _compute() {
    for (final route in _chain) {
      if (!route.isCurrent) return true;
    }
    return false;
  }

  void _apply(bool next, {required bool notify}) {
    if (next && (_mode?.value.enabled ?? true)) {
      _timer ??= Timer.periodic(poll, (_) => check());
    } else {
      _timer?.cancel();
      _timer = null;
    }
    if (next == _covered) return;
    _covered = next;
    if (notify) onChange();
  }

  static List<ModalRoute<Object?>> _routeChain(BuildContext context) {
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
}
