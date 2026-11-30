import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Bitta filtr kapsulasi ([CapsuleFilterBar]).
class CapsuleFilter<T> {
  const CapsuleFilter({required this.value, required this.label, this.count});

  final T value;
  final String label;

  /// Nom yonidagi son (null — son yo'q).
  final int? count;
}

/// Kapsula ko'rinishi: [solid] — ro'yxat filtri (tanlangani to'liq ko'k, oq
/// yozuv); [soft] — formadagi tezkor tanlov (`FormQuickChips`): tanlangani
/// och ko'k fon, ko'k chegara va ko'k yozuv.
enum CapsuleTone { solid, soft }

/// Qatorning joylashuvi ([CapsuleFilterBar.layoutOf]): kapsula ichidagi bo'sh
/// joy, kapsulalar orasi, shrift ko'paytuvchisi va qator surilishi.
typedef CapsuleRowLayout = ({double padding, double gap, double scale, bool scrolls});

/// Bitta kapsula tarkibining eni (qalin yozuvda): nom va son (yo'q — null).
typedef CapsuleMeasure = ({double label, double? count});

/// Filtr kapsulalari (Buyurtmalardagi "Tanish karta" filtri, 2026-11-20 —
/// umumiy): tanlangani — to'liq ko'k, oq yozuv; qolgani — oq, ingichka
/// chegara; nom yonida son.
///
/// **Doim BITTA qator** (2026-11-24, egasi: "yetim elementlar bo'lib
/// qolmasin" — `design/references/image copy 54.png`, "Vazifalarim"da 3 + 2
/// bo'lib tushgan kapsulalar): sig'sa — joyida turadi, kerak bo'lsa ichki bo'sh
/// joy [paddings] tartibida ixchamlashadi (16 → 12 → 9 pt; oraliq 8 → 6);
/// sig'masa — qator yonga suriladi. Shunda o'ng chetdagi kapsula yaqqol chiqib
/// turadi ([minPeek], [minHidden]) va chet so'nadi ([fadeWidth]) — davomi
/// borligi bilinadi; oxirigacha surilganda chap chetda ingichka "tilim"
/// qolmaydi. Tanlangan kapsula o'zi ko'rinadigan joyga (o'rtaga) suriladi —
/// faqat shu qator, sahifa emas. `Wrap` bilan ikkinchi qatorga o'tish YO'Q.
///
/// Hech narsa "…" bilan kesilmaydi; eng uzun nom bitta kapsulaga sig'masa
/// shrift hammasida bir xil kichrayadi ([minScale] gacha). Tanlanganda kapsula
/// eni o'zgarmaydi (nom joyi qalin yozuv enida), rang almashishi silliq
/// (~200 ms; "Harakatni kamaytirish"da darhol). Kapsula 44 pt, bosiladigan
/// joy 48 pt, eng tor kapsula [minPillWidth]. [paddings] bitta qiymatli bo'lsa
/// — ixchamlashmaydi (sig'masa shu ichki joy bilan suriladi).
///
/// [padding] — qator chetlaridagi joy: sahifa chetidan 16 pt ichida turgan
/// filtr qatorini ekran chetigacha surish uchun (ota-onasi gorizontal joysiz
/// bo'lsa) `EdgeInsets.symmetric(horizontal: 16)`. [semanticLabel] — guruh
/// nomi (ekran o'quvchi uchun).
///
/// Sahifa qoidasi (CLAUDE.md, "Dizayn qoidalari"): kirishda birinchi
/// kapsula — «Hammasi» va u tanlangan; tanlov almashganda ro'yxat
/// `FilterSwitcher` bilan silliq almashadi.
class CapsuleFilterBar<T> extends StatefulWidget {
  const CapsuleFilterBar({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.paddings = defaultPaddings,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
    this.tone = CapsuleTone.solid,
  });

  final List<CapsuleFilter<T>> items;
  final T value;
  final ValueChanged<T> onChanged;
  final List<double> paddings;

  /// Qator chetlaridagi joy (surilganda kapsulalar shu joy ichigacha boradi).
  final EdgeInsets padding;
  final String? semanticLabel;
  final CapsuleTone tone;

  /// Ichki bo'sh joy: oddiy → ixcham → eng ixcham.
  static const defaultPaddings = <double>[16, 12, 9];

  /// Kapsulalar orasidagi joy: oddiy ichki joyda 8, ixchamida 6.
  static double gapFor(double padding) => padding >= 16 ? 8 : 6;

  static const _countGap = 8.0;

  /// Kapsula chegarasi (chap + o'ng).
  static const _border = 2.0;

  /// Eng kichik shrift ko'paytuvchisi.
  static const minScale = 0.6;

  /// Qator chetidagi so'nish eni.
  static const fadeWidth = 20.0;

  /// Surilganda kesilgan kapsulaning kamida shunchasi ko'rinadi …
  static const minPeek = 32.0;

  /// … va kamida shunchasi ekran ortida qoladi (aks holda qator tugagandek ko'rinadi).
  static const minHidden = 24.0;

  /// Kapsulaning eng kichik eni (bosiladigan joy): qisqa nom ("All", "Все")
  /// ham shundan tor bo'lmaydi. Joylashuv hisobi ham, kapsula ham shuni oladi.
  static const minPillWidth = 48.0;

  /// Kapsula balandligi (bosiladigan joy — 48).
  static const pillHeight = 44.0;

  /// Nom va sonlarning bir qatordagi eni — qalin yozuvda (tanlangani shunday).
  static List<CapsuleMeasure> measureOf<T>(BuildContext context, List<CapsuleFilter<T>> items) {
    final style = (Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14)).copyWith(
      fontWeight: FontWeight.w700,
    );
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    double width(String s) {
      painter
        ..text = TextSpan(text: s, style: style)
        ..layout();
      return painter.width;
    }

    final out = [
      for (final item in items) (label: width(item.label), count: item.count == null ? null : width('${item.count}')),
    ];
    painter.dispose();
    return out;
  }

  /// Kapsula eni: nom (va son), ikki chetdagi ichki joy va chegara, lekin
  /// [minPillWidth] dan kam emas.
  static double _pill(CapsuleMeasure m, double padding, double scale) {
    final n = m.count;
    final content = m.label * scale + (n == null ? 0 : _countGap + n * scale);
    return math.max(minPillWidth, content + 2 * padding + _border);
  }

  /// Hamma kapsula bir qatorda turishi uchun kerakli en ([padding] ichki joy bilan).
  static double rowWidth<T>(BuildContext context, List<CapsuleFilter<T>> items, double padding) {
    final measures = measureOf(context, items);
    if (measures.isEmpty) return 0;
    var total = 0.0;
    for (final m in measures) {
      total += _pill(m, padding, 1);
    }
    return total + gapFor(padding) * (measures.length - 1);
  }

  /// [maxWidth] ga mos ichki joy: bir qatorga sig'adigan birinchisi, bo'lmasa — eng ixchami.
  static double paddingFor<T>(
    BuildContext context,
    List<CapsuleFilter<T>> items,
    double maxWidth,
    List<double> paddings,
  ) {
    for (final p in paddings) {
      if (rowWidth(context, items, p) <= maxWidth) return p;
    }
    return paddings.last;
  }

  /// Bitta uzun so'z (ruscha «Административные», 320 pt × matn ×2) o'z
  /// kapsulasiga — butun qatorga ham — sig'masa: hamma kapsulada shrift bir
  /// xil kichrayadi ([minScale] gacha). Joy yetarli yoki en cheksiz — 1.
  /// (Eski hisob; qator endi [layoutOf] bilan joylashadi.)
  static double scaleFor<T>(BuildContext context, List<CapsuleFilter<T>> items, double maxWidth, double padding) {
    if (!maxWidth.isFinite || maxWidth <= 0) return 1;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    double measure(String s, {bool word = false}) {
      painter
        ..text = TextSpan(text: s, style: style)
        ..layout();
      return word ? painter.minIntrinsicWidth : painter.width;
    }

    var k = 1.0;
    for (final item in items) {
      final n = item.count;
      final room = maxWidth - padding * 2 - _border - (n == null ? 0 : _countGap + measure('$n'));
      final word = measure(item.label, word: true);
      if (room > 0 && word > room) k = math.min(k, room / word * 0.98);
    }
    painter.dispose();
    return k.clamp(minScale, 1.0);
  }

  /// Surilganda tanlanadigan ichki joylar: [paddings] ning birinchisidan
  /// oxirgisigacha 0,25 pt qadam bilan (ko'zga farqi bilinmaydi, kesilish esa
  /// aniq tushadi). Bitta qiymat — faqat o'zi.
  static List<double> _scrollPaddings(List<double> paddings) {
    final hi = paddings.first;
    final lo = paddings.last;
    if (paddings.length == 1 || lo >= hi) return [hi];
    return [for (var p = hi; p >= lo - 0.001; p -= 0.25) p];
  }

  /// [measures] — kapsulalar tarkibining eni ([measureOf]), [maxWidth] —
  /// qator eni, [start]/[end] — chetlardagi joy ([padding]).
  ///
  /// Hammasi sig'sa — surilmaydi, ichki joy imkon qadar oddiy. Sig'masa —
  /// suriladi: eng keng kapsula qatorga sig'adigan shrift va shunday ichki joy
  /// tanlanadiki, qator boshida o'ngdagi kapsula yaqqol kesiladi ([minPeek],
  /// [minHidden]), oxirigacha surilganda esa chapda ingichka "tilim" qolmaydi.
  /// Ikkalasiga birdan erishib bo'lmasa: avvalo boshidagi belgi (davomi
  /// borligi), keyin oxirida eng kichik tilim.
  static CapsuleRowLayout layoutOf(
    List<CapsuleMeasure> measures,
    double maxWidth, {
    double start = 0,
    double end = 0,
    List<double> paddings = defaultPaddings,
  }) {
    final normal = paddings.first;
    if (measures.isEmpty || !maxWidth.isFinite || maxWidth <= 0) {
      return (padding: normal, gap: gapFor(normal), scale: 1, scrolls: false);
    }
    final room = maxWidth - start - end;
    for (final p in paddings) {
      final total = measures.fold(0.0, (a, m) => a + _pill(m, p, 1)) + gapFor(p) * (measures.length - 1);
      if (total <= room) return (padding: p, gap: gapFor(p), scale: 1, scrolls: false);
    }
    // Eng keng kapsula ham qatorga sig'sin (shrift hammasida bir xil).
    var scale = 1.0;
    for (final m in measures) {
      final n = m.count;
      final content = m.label + (n ?? 0);
      final avail = room - 2 * normal - _border - (n == null ? 0 : _countGap);
      if (content > 0 && avail < content) scale = math.min(scale, avail / content);
    }
    scale = scale.clamp(minScale, 1.0);
    var best = normal;
    var bestStart = double.infinity;
    var bestEnd = double.infinity;
    for (final p in _scrollPaddings(paddings)) {
      final pills = [for (final m in measures) _pill(m, p, scale)];
      final s = _startMiss(pills, gapFor(p), maxWidth, start);
      final e = _endMiss(pills, gapFor(p), maxWidth, start, end);
      if (s < bestStart || (s == bestStart && e < bestEnd)) {
        best = p;
        bestStart = s;
        bestEnd = e;
        if (s == 0 && e == 0) break;
      }
    }
    return (padding: best, gap: gapFor(best), scale: scale, scrolls: true);
  }

  /// Qator boshida (surilmagan) o'ng chet kesgan kapsula qancha pt
  /// "yetmaydi": 0 — kamida [minPeek] ko'rinadi va kamida [minHidden] chet
  /// ortida. Hech biri kesilmasa — davomi bilinmaydi (eng yomoni).
  static double _startMiss(List<double> pills, double gap, double maxWidth, double start) {
    var x = start;
    for (final w in pills) {
      final right = x + w;
      if (right > maxWidth) {
        return math.max(0.0, minPeek - (maxWidth - x)) + math.max(0.0, minHidden - (right - maxWidth));
      }
      x = right + gap;
    }
    return minPeek + minHidden;
  }

  /// Oxirigacha surilganda chap chetda qolgan kapsula bo'lagi qanchalik
  /// ingichka "tilim": 0 — chet kapsulalar orasiga tushadi, bo'lak 1 pt dan
  /// oshmaydi yoki kamida [minPeek]; aks holda shularning yaqinigacha masofa.
  static double _endMiss(List<double> pills, double gap, double maxWidth, double start, double end) {
    final total = start + pills.fold(0.0, (a, w) => a + w) + gap * (pills.length - 1) + end;
    final cut = total - maxWidth;
    var x = start;
    for (final w in pills) {
      final right = x + w;
      if (right > cut) {
        if (x >= cut) return 0;
        final shown = right - cut;
        return shown <= 1 || shown >= minPeek ? 0 : math.min(shown - 1, minPeek - shown);
      }
      x = right + gap;
    }
    return 0;
  }

  @override
  State<CapsuleFilterBar<T>> createState() => _CapsuleFilterBarState<T>();
}

class _CapsuleFilterBarState<T> extends State<CapsuleFilterBar<T>> {
  final _scroll = ScrollController();
  final _keys = <Object?, GlobalKey>{};

  GlobalKey _keyFor(T value) => _keys.putIfAbsent(value, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // Oldindan tanlangan kapsula (havoladan — masalan, oxirgisi) birinchi kadrdayoq ko'rinsin.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(animate: false));
  }

  @override
  void didUpdateWidget(CapsuleFilterBar<T> old) {
    super.didUpdateWidget(old);
    final changed = old.value != widget.value;
    if (changed || old.items.length != widget.items.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(animate: changed));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Tanlangan kapsulani qator o'rtasiga suradi (chetlarda — chetgacha).
  /// Faqat shu qator suriladi, sahifa emas.
  void _reveal({required bool animate}) {
    if (!mounted || !_scroll.hasClients) return;
    final position = _scroll.position;
    if (!position.hasContentDimensions || position.maxScrollExtent <= position.minScrollExtent) return;
    final target = _keys[widget.value]?.currentContext?.findRenderObject();
    if (target == null || !target.attached) return;
    unawaited(
      position.ensureVisible(
        target,
        alignment: 0.5,
        duration: animate ? motionDurationOf(context, const Duration(milliseconds: 280)) : Duration.zero,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _tap(T value) {
    if (value != widget.value) unawaited(HapticFeedback.selectionClick());
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14);
    final inset = widget.padding;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (context, c) {
          final measures = CapsuleFilterBar.measureOf(context, widget.items);
          final fit = CapsuleFilterBar.layoutOf(
            measures,
            c.maxWidth,
            start: inset.left,
            end: inset.right,
            paddings: widget.paddings,
          );
          final style = FitText.scaled(base, fit.scale);
          final room = c.maxWidth.isFinite
              ? math.max(CapsuleFilterBar.minPillWidth, c.maxWidth - inset.horizontal)
              : double.infinity;
          // Kalit faqat qiymatning birinchi kapsulasiga (takror qiymat — kalitsiz, GlobalKey to'qnashmasin).
          final keyed = <Object?>{};
          final row = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, item) in widget.items.indexed) ...[
                if (i > 0) SizedBox(width: fit.gap),
                _Pill(
                  key: keyed.add(item.value) ? _keyFor(item.value) : null,
                  label: item.label,
                  count: item.count,
                  selected: item.value == widget.value,
                  padding: fit.padding,
                  style: style,
                  labelWidth: measures[i].label * fit.scale,
                  maxWidth: room,
                  tone: widget.tone,
                  onTap: () => _tap(item.value),
                ),
              ],
            ],
          );
          final scroller = SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: inset,
            // Hammasi sig'sa — qator joyida turadi (o'lchovdagi bir piksel farq ham surilmaydi).
            physics: fit.scrolls ? null : const NeverScrollableScrollPhysics(),
            child: row,
          );
          return fit.scrolls ? _EdgeFade(controller: _scroll, child: scroller) : scroller;
        },
      ),
    );
  }
}

/// Qator chetlari surilganda so'nadi: chapda — boshi surilib ketganda, o'ngda —
/// davomi bo'lsa. So'nish faqat holat o'zgarganda harakatlanadi (tinch turganda
/// kadr yo'q); "Harakatni kamaytirish"da darhol.
class _EdgeFade extends StatefulWidget {
  const _EdgeFade({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  State<_EdgeFade> createState() => _EdgeFadeState();
}

class _EdgeFadeState extends State<_EdgeFade> {
  var _start = false;
  var _end = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    if (!mounted || !widget.controller.hasClients) return;
    final p = widget.controller.position;
    if (!p.hasContentDimensions || !p.hasPixels) return;
    final start = p.pixels > p.minScrollExtent + 0.5;
    final end = p.pixels < p.maxScrollExtent - 0.5;
    if (start != _start || end != _end) {
      setState(() {
        _start = start;
        _end = end;
      });
    }
  }

  /// Oq — ko'rinadi, shaffof — so'nadi ([BlendMode.dstIn]: faqat shaffoflik olinadi).
  Shader _shader(Rect rect, double start, double end) {
    final f = rect.width <= 0 ? 0.0 : (CapsuleFilterBar.fadeWidth / rect.width).clamp(0.0, 0.5);
    return LinearGradient(
      colors: [
        Colors.white.withValues(alpha: 1 - start),
        Colors.white,
        Colors.white,
        Colors.white.withValues(alpha: 1 - end),
      ],
      stops: [0, f, 1 - f, 1],
    ).createShader(rect);
  }

  @override
  Widget build(BuildContext context) {
    final duration = motionDurationOf(context, const Duration(milliseconds: 160));
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _sync();
        return false;
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _start ? 1 : 0),
        duration: duration,
        child: widget.child,
        builder: (context, start, child) => TweenAnimationBuilder<double>(
          tween: Tween(end: _end ? 1 : 0),
          duration: duration,
          child: child,
          builder: (context, end, child) =>
              ShaderMask(blendMode: BlendMode.dstIn, shaderCallback: (rect) => _shader(rect, start, end), child: child),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.padding,
    required this.style,
    required this.labelWidth,
    required this.maxWidth,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final double padding;

  /// Yozuv uslubi (qatordagi hamma kapsulada bir xil o'lchamda).
  final TextStyle style;

  /// Nom uchun joy — qalin yozuvdagi eni: tanlanganda kapsula kengaymaydi
  /// (qo'shnilari siljimaydi).
  final double labelWidth;

  /// Kapsula eni shundan oshmaydi (qator eni).
  final double maxWidth;
  final CapsuleTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final duration = motionDurationOf(context, const Duration(milliseconds: 200));
    final card = dark ? cs.surfaceContainerLow : cs.surface;
    final soft = tone == CapsuleTone.soft;
    // To'liq ko'k kapsula: qorong'i temada ham brendning asl ko'ki (oq matn 5.9:1).
    final solid = dark ? AppColors.brandBlue : cs.primary;
    // Och kapsulada yozuv ko'ki: qorong'i temada ochroq (kontrast).
    final softInk = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final Color fill;
    final Color edge;
    final Color ink;
    final Color countInk;
    if (!selected) {
      fill = card;
      edge = cs.outlineVariant;
      ink = cs.onSurface;
      countInk = cs.onSurfaceVariant;
    } else if (soft) {
      fill = Color.alphaBlend(cs.primary.withValues(alpha: dark ? 0.18 : 0.08), card);
      edge = softInk;
      ink = softInk;
      countInk = softInk;
    } else {
      fill = solid;
      edge = solid;
      ink = cs.onPrimary;
      countInk = cs.onPrimary.withValues(alpha: 0.8);
    }
    // Text faqat o'lchamni oladi: rang va qalinlik — silliq almashadigan
    // [AnimatedDefaultTextStyle] dan.
    final size = TextStyle(fontSize: style.fontSize);
    final n = count;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            // 44 pt kapsula, bosiladigan joy 48 pt.
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(
                  minHeight: CapsuleFilterBar.pillHeight,
                  minWidth: CapsuleFilterBar.minPillWidth,
                ),
                padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: edge),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: labelWidth),
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          style: style.copyWith(color: ink, fontWeight: selected ? FontWeight.w700 : FontWeight.w600),
                          child: Text(label, textAlign: TextAlign.center, style: size),
                        ),
                      ),
                    ),
                    if (n != null) ...[
                      const SizedBox(width: CapsuleFilterBar._countGap),
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        style: style.copyWith(color: countInk, fontWeight: FontWeight.w700),
                        child: Text('$n', style: size),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
