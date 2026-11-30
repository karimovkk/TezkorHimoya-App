import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';

/// Filtr varianti: qiymat, yozuv va ixtiyoriy belgi (masalan, reyting yulduzi).
class FilterChoice<T> {
  const FilterChoice({required this.value, required this.label, this.icon, this.iconColor});

  final T value;
  final String label;
  final IconData? icon;
  final Color? iconColor;
}

/// Filtrlar oynasidagi elementlarning umumiy ko'rinishi va joylashuvi
/// (variantlar, yo'nalishlar, tanlash qatorlari).
abstract final class FilterTile {
  static const gap = 8.0;
  static const minHeight = 44.0;
  static const radius = AppTheme.radiusMd;
  static const border = 1.5;

  /// Tanlangan: ko'kka moyil och fon va 1,5 pt ko'k chegara; tanlanmagan:
  /// kulrang sirt (qorong'i temada — ochroq), chegara fon rangida (o'lcham sakramaydi).
  static BoxDecoration decoration(ThemeData theme, {required bool selected}) {
    final cs = theme.colorScheme;
    final bg = selected
        ? AppTone.info.colors(cs).$1
        : (theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainer);
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: selected ? cs.primary : bg, width: border),
    );
  }

  /// Yozuv rangi: tanlangani — ko'k (qorong'i temada kontrast uchun ochroq ko'k).
  static Color foreground(ThemeData theme, {required bool selected}) {
    final cs = theme.colorScheme;
    if (!selected) return cs.onSurface;
    return theme.brightness == Brightness.dark ? AppTone.info.colors(cs).$2 : cs.primary;
  }

  /// [text] [maxWidth] ichida ko'pi bilan [maxLines] qatorga sig'ishi va eng
  /// uzun so'zi bo'linmasligi uchun shrift ko'paytuvchisi (1 — o'zgarmaydi,
  /// eng kami [min]). Yozuv hech qachon "…" bilan kesilmaydi — kichrayadi.
  static double fitScale({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required TextScaler scaler,
    required TextDirection direction,
    required int maxLines,
    double min = 0.6,
  }) {
    final size = style.fontSize ?? 14;
    bool fits(double k) {
      final p = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontSize: size * k),
        ),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      // Eng uzun so'z — cheklanmagan joylashuvda o'lchanadi: cheklangan
      // joylashuvdan keyingi `minIntrinsicWidth` so'z bo'laklarini o'lchaydi va
      // "Английски / й" kabi bo'linishni sezmaydi.
      final word = p.minIntrinsicWidth;
      p.layout(maxWidth: math.max(0, maxWidth));
      final ok = word <= maxWidth + 0.01 && p.computeLineMetrics().length <= maxLines;
      p.dispose();
      return ok;
    }

    var k = 1.0;
    while (k > min && !fits(k)) {
      k = math.max(min, k - 0.04);
    }
    return k;
  }

  /// [n] ta elementni [rows] qatorga teng bo'ladi (masalan, 5 → 3 + 2).
  static List<int> balanced(int n, int rows) {
    final r = math.max(1, rows);
    return [for (var i = 0; i < r; i++) n ~/ r + (i < n % r ? 1 : 0)];
  }

  /// Teng qatorlar: har qatordagi elementlar eni teng va qatorni chetdan
  /// chetgacha to'ldiradi (oxirgi qatordagilar ham — yolg'iz "yetim" element
  /// qolmaydi); bir qatordagilar bo'yi teng.
  static Widget rows({required List<int> counts, required List<Widget> children}) {
    var i = 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < counts.length; r++) ...[
          if (r > 0) const SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < counts[r]; c++) ...[
                  if (c > 0) const SizedBox(width: gap),
                  Expanded(child: children[i++]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Bitta qiymat tanlanadigan guruh: variantlar teng enli qatorlarda
/// (segmentli boshqaruv). [maxPerRow] dan ko'p bo'lsa — qatorlarga teng
/// bo'linadi. Yozuv sig'masa guruhdagi hamma yozuv birdek biroz kichrayadi,
/// juda uzun bo'lsa ikki qatorga o'tadi (so'z o'rtasidan bo'linmaydi).
class FilterChoiceGrid<T> extends StatelessWidget {
  const FilterChoiceGrid({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.maxPerRow,
  });

  final List<FilterChoice<T>> choices;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Qatordagi eng ko'p variant (null — hammasi bitta qatorda).
  final int? maxPerRow;

  static const _pad = 6.0;
  static const _iconSize = 14.0;
  static const _iconGap = 4.0;

  /// Bir qatorda shundan ko'p kichraysa — yozuvlar ikki qatorga o'tadi.
  static const _oneLineMin = 0.85;

  static TextStyle _base(ThemeData theme) =>
      theme.textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.2);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final base = _base(theme);
    return LayoutBuilder(
      builder: (context, c) {
        final n = choices.length;
        final per = math.max(1, math.min(maxPerRow ?? n, n));
        final counts = FilterTile.balanced(n, (n / per).ceil());
        final tile = (c.maxWidth - (counts.first - 1) * FilterTile.gap) / counts.first;
        double scale(int lines) => choices
            .map(
              (o) => FilterTile.fitScale(
                text: o.label,
                style: base,
                maxWidth: tile - 2 * (_pad + FilterTile.border) - (o.icon != null ? _iconSize + _iconGap : 0),
                scaler: scaler,
                direction: direction,
                maxLines: lines,
              ),
            )
            .fold(1.0, math.min);
        var lines = 1;
        var k = scale(1);
        if (k < _oneLineMin) {
          lines = 2;
          k = scale(2);
        }
        return FilterTile.rows(
          counts: counts,
          children: [
            for (final o in choices)
              _ChoiceTile<T>(
                choice: o,
                selected: o.value == selected,
                scale: k,
                lines: lines,
                onTap: () => onSelected(o.value),
              ),
          ],
        );
      },
    );
  }
}

class _ChoiceTile<T> extends StatelessWidget {
  const _ChoiceTile({
    required this.choice,
    required this.selected,
    required this.scale,
    required this.lines,
    required this.onTap,
  });

  final FilterChoice<T> choice;
  final bool selected;
  final double scale;
  final int lines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = FilterTile.foreground(theme, selected: selected);
    final base = FilterChoiceGrid._base(theme);
    final style = base.copyWith(
      fontSize: (base.fontSize ?? 14) * scale,
      color: fg,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
    );
    final radius = BorderRadius.circular(FilterTile.radius);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: motionOf(context),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(minHeight: FilterTile.minHeight),
        decoration: FilterTile.decoration(theme, selected: selected),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: FilterChoiceGrid._pad, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (choice.icon != null) ...[
                    Icon(choice.icon, size: FilterChoiceGrid._iconSize, color: choice.iconColor ?? fg),
                    const SizedBox(width: FilterChoiceGrid._iconGap),
                  ],
                  Flexible(
                    child: Text(
                      choice.label,
                      textAlign: TextAlign.center,
                      maxLines: lines,
                      softWrap: lines > 1,
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
