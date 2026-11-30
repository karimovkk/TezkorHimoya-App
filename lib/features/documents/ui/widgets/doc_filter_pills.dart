import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Qatorning joylashuvi ([DocFilterPills.layoutOf]): kapsula ichidagi bo'sh
/// joy, kapsulalar orasi, shrift ko'paytuvchisi va qator surilishi.
typedef DocPillsLayout = ({double padding, double gap, double scale, bool scrolls});

/// Kapsula filtr — Buyurtmalar filtri uslubida: tanlangani to'liq ko'k, oq
/// yozuv; qolgani oq, ingichka chegara. Bosiladigan joy ≥ 48 pt.
///
/// **Doim bitta qator** (C2, 2026-11-23 — Saidbek aka: ikki qatorga tushgan
/// kapsulalar "xunuk"): sig'sa — joyida turadi (kerak bo'lsa ichki bo'sh joy
/// 16 → 12 → 9 pt ixchamlashadi, Buyurtmalar filtri qoidasi); sig'masa —
/// qator yonga suriladi. Shunda oxirgi ko'rinib turgan kapsula yarmigacha
/// chiqib turadi va cheti so'nadi — davomi borligi bilinadi. Tanlangan
/// kapsula o'zi ko'rinadigan joyga (o'rtaga) suriladi. Hech narsa "…" bilan
/// kesilmaydi; eng uzun nom ham bitta kapsulaga sig'adi (kerak bo'lsa shrift
/// hammasida bir xil kichrayadi). Ekran o'quvchi har kapsulani tanlanadigan
/// tugma deb o'qiydi ([semanticLabel] — guruh nomi).
///
/// [padding] — qator chetlaridagi joy (ekran chetidan 16 pt): kapsulalar
/// surilganda ekran chetigacha boradi.
class DocFilterPills<T> extends StatefulWidget {
  const DocFilterPills({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.padding = EdgeInsets.zero,
  });

  /// Qiymat va yozuv, tartibda.
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final String? semanticLabel;
  final EdgeInsets padding;

  /// Kapsula ichidagi bo'sh joy: oddiy → ixcham → eng ixcham.
  static const paddings = <double>[16, 12, 9];

  /// Qator surilganda tanlanadigan ichki joylar: 16 dan 9 gacha, 0,25 pt
  /// qadam bilan (ko'zga farqi bilinmaydi, kesilish esa aniq tushadi).
  static final _scrollPaddings = [for (var p = paddings.first; p >= paddings.last; p -= 0.25) p];

  /// Kapsulalar orasidagi joy: oddiy ichki joyda 8, ixchamida 6.
  static double gapFor(double padding) => padding >= 16 ? 8 : 6;

  /// Shrift shundan kichraymaydi.
  static const minScale = 0.6;

  /// Qator chetidagi so'nish eni.
  static const fadeWidth = 20.0;

  /// Surilganda kesilgan kapsulaning kamida shunchasi ko'rinadi …
  static const minPeek = 32.0;

  /// … va kamida shunchasi ekran ortida qoladi (aks holda qator tugagandek ko'rinadi).
  static const minHidden = 24.0;

  /// Kapsula chegarasi (chap + o'ng).
  static const _border = 2.0;

  /// Kapsulaning eng kichik eni (bosiladigan joy): qisqa nom ("All", "Все")
  /// ham shundan tor bo'lmaydi. Joylashuv hisobi ham, [_Pill] ham shuni oladi.
  static const minPillWidth = 48.0;

  /// [labels] — nomlarning bir qatordagi eni (qalin yozuvda), [maxWidth] —
  /// qator eni, [start]/[end] — chetlardagi joy.
  ///
  /// Hammasi sig'sa — surilmaydi, ichki joy imkon qadar oddiy. Sig'masa —
  /// suriladi: eng uzun nom bitta kapsulaga sig'adigan shrift va shunday
  /// ichki joy tanlanadiki, qator boshida o'ngdagi kapsula yaqqol kesiladi
  /// ([minPeek], [minHidden]), oxirigacha surilganda esa chapda ingichka
  /// "tilim" qolmaydi (oxirgi kapsula tanlanganda qator o'sha holatda turadi).
  /// Ikkalasiga birdan erishib bo'lmasa: avvalo boshidagi belgi (davomi
  /// borligi), keyin oxirida eng kichik tilim.
  static DocPillsLayout layoutOf(List<double> labels, double maxWidth, {double start = 0, double end = 0}) {
    final normal = paddings.first;
    if (labels.isEmpty || !maxWidth.isFinite || maxWidth <= 0) {
      return (padding: normal, gap: gapFor(normal), scale: 1, scrolls: false);
    }
    final room = maxWidth - start - end;
    for (final p in paddings) {
      if (_pills(labels, p, 1).fold(0.0, (a, w) => a + w) + gapFor(p) * (labels.length - 1) <= room) {
        return (padding: p, gap: gapFor(p), scale: 1, scrolls: false);
      }
    }
    final widest = labels.reduce(math.max);
    final scale = widest <= 0 ? 1.0 : ((room - 2 * normal - _border) / widest).clamp(minScale, 1.0);
    // 16 dan 9 gacha: ikkala chet ham toza bo'lgan birinchi (eng katta) ichki
    // joy; bo'lmasa — boshidagi kamchiligi, keyin oxiridagisi eng kami.
    var best = normal;
    var bestStart = double.infinity;
    var bestEnd = double.infinity;
    for (final p in _scrollPaddings) {
      final pills = _pills(labels, p, scale);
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

  /// Kapsulalar eni: nom, ikki chetdagi ichki joy va chegara, lekin
  /// [minPillWidth] dan kam emas (ekrandagi kapsula ham shunday).
  static List<double> _pills(List<double> labels, double p, double scale) => [
    for (final w in labels) math.max(minPillWidth, w * scale + 2 * p + _border),
  ];

  /// Qator boshida (surilmagan) ekranning o'ng cheti kesgan kapsula qancha
  /// pt "yetmaydi": 0 — kamida [minPeek] ko'rinadi va kamida [minHidden]
  /// ekran ortida. Hech biri kesilmasa — davomi bilinmaydi (eng yomoni).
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
  /// oshmaydi (ko'rinmaydi) yoki kamida [minPeek]; aks holda shularning
  /// yaqinigacha masofa.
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
  State<DocFilterPills<T>> createState() => _DocFilterPillsState<T>();
}

class _DocFilterPillsState<T> extends State<DocFilterPills<T>> {
  final _scroll = ScrollController();
  final _keys = <T, GlobalKey>{};

  GlobalKey _keyFor(T value) => _keys.putIfAbsent(value, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // Oldindan tanlangan kapsula (masalan, oxirgisi) birinchi kadrdayoq ko'rinsin.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(animate: false));
  }

  @override
  void didUpdateWidget(DocFilterPills<T> old) {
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

  /// Nomlarning bir qatordagi eni — qalin yozuvda (tanlangani shunday).
  List<double> _measure(BuildContext context, TextStyle base) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    final bold = base.copyWith(fontWeight: FontWeight.w700);
    final widths = [
      for (final (_, label) in widget.items)
        (painter
              ..text = TextSpan(text: label, style: bold)
              ..layout())
            .width,
    ];
    painter.dispose();
    return widths;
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
          final labels = _measure(context, base);
          final fit = DocFilterPills.layoutOf(labels, c.maxWidth, start: inset.left, end: inset.right);
          final style = FitText.scaled(base, fit.scale);
          final room = math.max(48.0, c.maxWidth - inset.horizontal);
          return _EdgeFade(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: inset,
              // Hammasi sig'sa — qator joyida turadi (o'lchovdagi bir piksel farq ham surilmaydi).
              physics: fit.scrolls ? null : const NeverScrollableScrollPhysics(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, (v, label)) in widget.items.indexed) ...[
                    if (i > 0) SizedBox(width: fit.gap),
                    KeyedSubtree(
                      key: ValueKey('doc-pill-$v'),
                      child: _Pill(
                        key: _keyFor(v),
                        label: label,
                        selected: v == widget.value,
                        padding: fit.padding,
                        style: style,
                        labelWidth: labels[i] * fit.scale,
                        maxWidth: room,
                        onTap: () => widget.onChanged(v),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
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
  var _end = false;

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
    final f = rect.width <= 0 ? 0.0 : (DocFilterPills.fadeWidth / rect.width).clamp(0.0, 0.5);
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
    required this.selected,
    required this.padding,
    required this.style,
    required this.labelWidth,
    required this.maxWidth,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double padding;

  /// Yozuv uslubi (qatordagi hamma kapsulada bir xil o'lchamda).
  final TextStyle style;

  /// Kapsula eni shundan oshmaydi (qator eni).
  /// Nom uchun joy — qalin yozuvdagi eni: tanlanganda kapsula kengaymaydi
  /// (qo'shnilari siljimaydi).
  final double labelWidth;

  final double maxWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final duration = motionDurationOf(context, const Duration(milliseconds: 200));
    // Tanlangan kapsula foni: qorong'i temada ham brendning asl ko'ki (oq matn kontrasti yetarli).
    final fill = dark ? AppColors.brandBlue : cs.primary;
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
                constraints: const BoxConstraints(minHeight: 44, minWidth: DocFilterPills.minPillWidth),
                padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? fill : (dark ? cs.surfaceContainerLow : cs.surface),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: selected ? fill : cs.outlineVariant),
                ),
                // Qator — yozuv kapsula balandligida o'rtada turadi.
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: labelWidth),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: style.copyWith(
                            color: selected ? cs.onPrimary : cs.onSurface,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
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
