import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Bitta tanlov kartasi ([FormChoiceCards]): qiymat, to'liq nom va glif
/// (rasm — [image], `assets/images/glyphs/*.png`, yoki belgi — [icon]).
class FormChoice<T> {
  const FormChoice({required this.value, required this.label, this.icon, this.image});

  final T value;
  final String label;
  final IconData? icon;
  final String? image;
}

/// To'r rejasi: ustunlar, hamma karta uchun bitta shrift ulushi va nom qatorlari.
typedef FormChoicePlan = ({int columns, double scale, int lines});

/// Tur yoki holat tanlovi — glifli kartalar to'ri (SOS vaziyatlari va Tezkor
/// sohalari uslubida; kapsula chiplar o'rniga): oq karta, tepada fonsiz glif,
/// ostida TO'LIQ nom. Tanlangani — ko'k chegara, och ko'k fon va burchakda
/// ✓ (holat faqat rang bilan emas); almashish 180 ms ("Harakatni
/// kamaytirish"da darhol), bosilganda yengil tebranish.
///
/// Bitta tanlov — [value]; bir nechta — [values] (berilsa, [value] e'tiborga
/// olinmaydi). [onChanged] bosilgan kartaning qiymatini beradi (ko'p
/// tanlovda — qo'shish/olishni chaqiruvchi hal qiladi); null — tanlab
/// bo'lmaydi (so'rov ketmoqda). [error] — hech biri tanlanmay yuborildi.
///
/// To'r: odatda 3 ustun ([maxColumns]); tor ekran yoki katta matnda — 2;
/// juda katta matnda — 1 ustun, karta yotiq qator (glif chapda). Shrift
/// hamma kartada BITTA, nom qatorlari ham bir xil — kartalar bir xil
/// balandlikda, hech narsa kesilmaydi, so'z o'rtasidan bo'linmaydi. 4 ta
/// tanlov — 2 + 2. To'r oxirgi qatorigacha TO'LA (yetim karta yo'q): oxirgi
/// qatordagi qolgan kartalar qator enini teng bo'lib oladi, yolg'iz qolgan
/// bitta karta esa to'liq enli yotiq qator bo'ladi (glif chapda).
///
/// ```dart
/// FormChoiceCards<EventType>(
///   choices: [for (final t in EventType.values) FormChoice(value: t, label: t.label(l), image: t.glyph)],
///   value: _type,
///   onChanged: (t) => setState(() => _type = t),
/// )
/// ```
class FormChoiceCards<T> extends StatelessWidget {
  const FormChoiceCards({
    super.key,
    required this.choices,
    required this.onChanged,
    this.value,
    this.values,
    this.error = false,
    this.maxColumns = 3,
  });

  final List<FormChoice<T>> choices;
  final ValueChanged<T>? onChanged;
  final T? value;
  final Set<T>? values;
  final bool error;
  final int maxColumns;

  static const gap = 10.0;

  /// Uch ustunda nomlar shu ulushgacha kichraysa ham mayli.
  static const threeColumnScale = 0.85;

  /// Ikki ustunda — shu ulushgacha; ko'proq kerak bo'lsa — bitta ustun.
  static const twoColumnScale = 0.8;

  bool _isSelected(T v) => values?.contains(v) ?? v == value;

  /// Ustunlar va umumiy shrift: [labels] — kartalar nomlari, [width] — to'r eni.
  static FormChoicePlan planOf(
    List<String> labels,
    TextStyle style,
    double width,
    TextScaler scaler,
    TextDirection direction, {
    int maxColumns = 3,
  }) {
    FormChoicePlan at(int columns) {
      final row = columns == 1;
      final inner = _ChoiceTile.innerWidth((width - gap * (columns - 1)) / columns, row: row);
      var k = 1.0;
      for (final label in labels) {
        k = math.min(k, _ChoiceTile.scaleFor(label, style, inner, scaler, direction));
      }
      // Kartada nom kamida ikki qator joy oladi (qisqa nomli karta ham bir xil
      // balandlikda); yotiq qatorda — kamida bitta.
      var lines = row ? 1 : 2;
      for (final label in labels) {
        lines = math.max(
          lines,
          _ChoiceTile.linesAt(
            label,
            style,
            k,
            inner,
            scaler,
            direction,
            align: row ? TextAlign.start : TextAlign.center,
          ),
        );
      }
      return (columns: columns, scale: k, lines: lines);
    }

    final count = labels.length;
    // 4 ta — 2 + 2 (3 + 1 da yolg'iz karta qolardi); kam tanlovda ustun ortiqcha emas.
    var top = math.max(1, math.min(maxColumns, 3));
    if (count == 4 && top == 3) top = 2;
    top = math.max(1, math.min(top, count));
    if (top >= 3) {
      final three = at(3);
      if (three.scale >= threeColumnScale) return three;
    }
    if (top >= 2) {
      final two = at(2);
      if (two.scale >= twoColumnScale) return two;
    }
    return at(1);
  }

  @override
  Widget build(BuildContext context) {
    final style = _ChoiceTile.labelStyle(Theme.of(context));
    final pick = onChanged;
    return LayoutBuilder(
      builder: (context, c) {
        final plan = planOf(
          [for (final ch in choices) ch.label],
          style,
          c.maxWidth,
          MediaQuery.textScalerOf(context),
          Directionality.of(context),
          maxColumns: maxColumns,
        );
        final columns = plan.columns;
        final multi = values != null;
        Widget tile(int i) {
          final ch = choices[i];
          return _ChoiceTile(
            key: ValueKey<Object?>('form-choice-${ch.value}'),
            label: ch.label,
            icon: ch.icon,
            image: ch.image,
            selected: _isSelected(ch.value),
            multi: multi,
            error: error,
            scale: plan.scale,
            lines: plan.lines,
            row: columns == 1,
            onTap: pick == null
                ? null
                : () {
                    unawaited(HapticFeedback.selectionClick());
                    pick(ch.value);
                  },
          );
        }

        // Yolg'iz qolgan karta — to'liq enli yotiq qator (shrift to'rdagidek).
        Widget lone(int i) {
          final ch = choices[i];
          final lines = _ChoiceTile.linesAt(
            ch.label,
            style,
            plan.scale,
            _ChoiceTile.innerWidth(c.maxWidth, row: true),
            MediaQuery.textScalerOf(context),
            Directionality.of(context),
            align: TextAlign.start,
          );
          return _ChoiceTile(
            key: ValueKey<Object?>('form-choice-${ch.value}'),
            label: ch.label,
            icon: ch.icon,
            image: ch.image,
            selected: _isSelected(ch.value),
            multi: multi,
            error: error,
            scale: plan.scale,
            lines: lines,
            row: true,
            onTap: pick == null
                ? null
                : () {
                    unawaited(HapticFeedback.selectionClick());
                    pick(ch.value);
                  },
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < choices.length; i += columns) ...[
              if (i > 0) const SizedBox(height: gap),
              if (columns > 1 && i == choices.length - 1)
                lone(i)
              else
                // To'lmagan oxirgi qator ham to'la: kartalar qator enini teng bo'lib oladi.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var j = i; j < math.min(i + columns, choices.length); j++) ...[
                      if (j > i) const SizedBox(width: gap),
                      Expanded(child: tile(j)),
                    ],
                  ],
                ),
            ],
          ],
        );
      },
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.label,
    required this.icon,
    required this.image,
    required this.selected,
    required this.multi,
    required this.onTap,
    required this.error,
    required this.scale,
    required this.lines,
    required this.row,
  });

  final String label;
  final IconData? icon;
  final String? image;
  final bool selected;
  final bool multi;
  final VoidCallback? onTap;
  final bool error;
  final double scale;
  final int lines;
  final bool row;

  static const padding = EdgeInsets.fromLTRB(6, 14, 6, 10);
  static const rowPadding = EdgeInsetsDirectional.fromSTEB(12, 10, 10, 10);
  static const fontSize = 13.0;
  static const lineHeight = 1.2;
  static const glyphSize = 36.0;
  static const glyphBox = 40.0;
  static const rowGap = 12.0;
  static const rowCheckGap = 8.0;

  /// Chegara (tanlanganda ham shu qalinlikda — mazmun siljimaydi).
  static const border = 1.5;
  static const minScale = 0.5;
  static const radius = 18.0;

  static TextStyle labelStyle(ThemeData theme) =>
      theme.textTheme.labelLarge!.copyWith(fontSize: fontSize, height: lineHeight, letterSpacing: 0);

  /// Nom joyining eni ([cell] — karta eni).
  static double innerWidth(double cell, {bool row = false}) => row
      ? cell - rowPadding.horizontal - border * 2 - glyphBox - rowGap - rowCheckGap - FormCheckMark.size
      : cell - padding.horizontal - border * 2;

  /// Eng uzun so'z [maxWidth] ga sig'adigan shrift ko'paytuvchisi ([minScale] gacha).
  static double scaleFor(String label, TextStyle style, double maxWidth, TextScaler scaler, TextDirection direction) {
    final painter = TextPainter(textDirection: direction, textScaler: scaler);
    double word(double k) {
      painter
        ..text = TextSpan(text: label, style: FitText.scaled(style, k))
        ..layout();
      return painter.minIntrinsicWidth;
    }

    var k = 1.0;
    // Harflar orasi va shrift chiziqli kichraymaydi — bir necha marta o'lchanadi.
    for (var pass = 0; pass < 4; pass++) {
      final w = word(k);
      if (w <= maxWidth || k <= minScale) break;
      k = math.max(minScale, k * maxWidth / w * 0.99);
    }
    painter.dispose();
    return k;
  }

  /// [k] shriftda nom [maxWidth] enda necha qator egallaydi.
  static int linesAt(
    String label,
    TextStyle style,
    double k,
    double maxWidth,
    TextScaler scaler,
    TextDirection direction, {
    TextAlign align = TextAlign.center,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: FitText.scaled(style, k)),
      textDirection: direction,
      textScaler: scaler,
      textAlign: align,
    )..layout(maxWidth: math.max(0, maxWidth));
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return math.max(1, lines);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final duration = motionDurationOf(context, const Duration(milliseconds: 180));
    final shape = BorderRadius.circular(radius);
    final card = dark ? cs.surfaceContainerLow : cs.surface;
    // Fon shaffof emas: aks holda ostidagi soya ko'rinib, tanlangan karta kulrang tusga kiradi.
    final fill = selected ? Color.alphaBlend(cs.primary.withValues(alpha: dark ? 0.16 : 0.08), card) : card;
    final Color edge;
    if (selected) {
      edge = cs.primary;
    } else if (error) {
      edge = cs.error.withValues(alpha: 0.6);
    } else {
      edge = dark ? cs.outlineVariant : cs.outlineVariant.withValues(alpha: 0);
    }
    final ink = selected ? cs.primary : cs.onSurface;
    // Tanlangani — ko'k, qolganlari — kulrang (tanlov aniq ko'rinsin).
    final glyphColor = onTap == null
        ? cs.onSurfaceVariant.withValues(alpha: 0.6)
        : (selected ? cs.primary : cs.onSurfaceVariant);
    final labelBox = MediaQuery.textScalerOf(context).scale(fontSize * scale) * lineHeight * lines + 2;
    final check = FormCheckMark(on: selected, duration: duration);
    final text = AnimatedDefaultTextStyle(
      duration: duration,
      style: FitText.scaled(labelStyle(theme), scale).copyWith(color: ink),
      child: Text(label, maxLines: lines, textAlign: row ? TextAlign.start : TextAlign.center),
    );
    final Widget glyph = icon != null || image != null
        ? TintedGlyph(icon: icon, image: image, size: glyphSize, color: glyphColor)
        : const SizedBox.shrink();

    final Widget content = row
        ? Padding(
            padding: rowPadding,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: glyphBox,
                  child: Center(child: glyph),
                ),
                const SizedBox(width: rowGap),
                Expanded(
                  child: SizedBox(
                    height: labelBox,
                    child: Align(alignment: AlignmentDirectional.centerStart, child: text),
                  ),
                ),
                const SizedBox(width: rowCheckGap),
                check,
              ],
            ),
          )
        : Stack(
            children: [
              Padding(
                padding: padding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: glyphBox,
                      child: Center(child: glyph),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: labelBox,
                      child: Center(child: text),
                    ),
                  ],
                ),
              ),
              PositionedDirectional(top: 8, end: 8, child: check),
            ],
          );

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: !multi,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        enabled: onTap != null,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: shape,
            border: Border.all(color: edge, width: border),
            boxShadow: dark
                ? null
                : [
                    BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
                    BoxShadow(color: cs.shadow.withValues(alpha: 0.03), blurRadius: 3, offset: const Offset(0, 1)),
                  ],
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(onTap: onTap, child: content),
          ),
        ),
      ),
    );
  }
}

/// Tanlangan kartaning burchagidagi ko'k doira ichidagi "✓": tanlanganda
/// "otilib" chiqadi, olinganda yo'qoladi.
class FormCheckMark extends StatelessWidget {
  const FormCheckMark({super.key, required this.on, required this.duration});

  final bool on;
  final Duration duration;

  static const size = 18.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: AnimatedScale(
        scale: on ? 1 : 0,
        duration: duration,
        curve: on ? Curves.easeOutBack : Curves.easeIn,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary),
          child: SizedBox.square(
            dimension: size,
            child: Icon(AppIcons.check, size: 12, color: cs.onPrimary),
          ),
        ),
      ),
    );
  }
}
