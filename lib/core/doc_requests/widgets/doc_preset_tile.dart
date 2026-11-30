import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// Bitta hujjat turi ("Qaysi hujjat kerak?") — Tezkor advokat formasidagi
/// "Muammo qaysi sohaga tegishli?" kartasi va SOS vaziyat kartasining
/// tasdiqlangan uslubi (2026-11-21; kapsula chiplar rad etilgan — "yondashuv
/// juda oddiy, g'alati select joylashuvi"): oq karta, tepada fonsiz bir rangli
/// glif ([glyph] — "Xizmatlar" uslubidagi PNG, tema ko'kiga bo'yaladi), ostida
/// TO'LIQ nom ("Mehnat shartnomasi").
///
/// Bittasi tanlanadi. Tanlangani — ko'k chegara, och ko'k fon va burchakda ✓
/// (holat faqat rang bilan emas). Oyna foni ham oq — tanlanmagan karta
/// ingichka kulrang chegara va yumshoq soya bilan ajralib turadi.
///
/// [row] — bitta ustunli to'r (tor ekranda juda katta matn): karta yotiq
/// qator — chapda glif, o'rtada nom, o'ngda ✓.
///
/// Nom kesilmaydi va so'z o'rtasidan bo'linmaydi: shrift ([scale]) — to'rdagi
/// HAMMA karta uchun bitta, qatorlar soni ([lines]) — eng ko'p qatorlisiniki:
/// kartalar bir xil balandlikda, nomlar bir xil shriftda.
class DocPresetTile extends StatelessWidget {
  const DocPresetTile({
    super.key,
    required this.label,
    required this.glyph,
    required this.selected,
    required this.onTap,
    this.scale = 1,
    this.lines = 2,
    this.row = false,
  });

  final String label;

  /// Bir rangli rasm yo'li (`assets/images/...png`).
  final String glyph;
  final bool selected;

  /// null — tanlab bo'lmaydi (so'rov ketyapti).
  final VoidCallback? onTap;

  /// Nom shrifti ko'paytuvchisi (to'rda hamma karta uchun bir xil).
  final double scale;

  /// Nom uchun ajratilgan qatorlar (to'rdagi hamma karta uchun bir xil).
  final int lines;

  /// Yotiq qator (bitta ustun).
  final bool row;

  static const padding = EdgeInsets.fromLTRB(6, 14, 6, 10);

  /// Yotiq qatordagi ichki joy.
  static const rowPadding = EdgeInsetsDirectional.fromSTEB(12, 10, 10, 10);
  static const fontSize = 13.0;
  static const lineHeight = 1.2;
  static const glyphWidth = 50.0;
  static const glyphHeight = 40.0;

  /// Yotiq qatorda glif va nom orasi, nom va ✓ orasi.
  static const rowGap = 12.0;
  static const rowCheckGap = 8.0;

  /// Burchakdagi ✓ doirasi.
  static const checkSize = 18.0;

  /// Chegara (tanlanganda ham shu qalinlikda — kontent siljimaydi).
  static const border = 1.5;

  /// Uzun so'z shu nisbatgacha kichrayadi.
  static const minScale = 0.5;
  static const radius = 18.0;

  static TextStyle labelStyle(ThemeData theme) =>
      theme.textTheme.labelLarge!.copyWith(fontSize: fontSize, height: lineHeight, letterSpacing: 0);

  /// Nom joyining eni ([cell] — karta eni).
  static double innerWidth(double cell, {bool row = false}) => row
      ? cell - rowPadding.horizontal - border * 2 - glyphWidth - rowGap - rowCheckGap - checkSize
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
    final still = reduceMotionOf(context);
    final duration = still ? Duration.zero : const Duration(milliseconds: 180);
    final shape = BorderRadius.circular(radius);
    final card = dark ? cs.surfaceContainerLow : cs.surface;
    // Fon shaffof emas: aks holda ostidagi soya ko'rinib, tanlangan karta kulrang tusga kiradi.
    final fill = selected ? Color.alphaBlend(cs.primary.withValues(alpha: dark ? 0.16 : 0.08), card) : card;
    final edge = selected ? cs.primary : cs.outlineVariant.withValues(alpha: dark ? 1 : 0.8);
    final base = labelStyle(theme).copyWith(color: selected ? cs.primary : cs.onSurface);
    final labelBox = MediaQuery.textScalerOf(context).scale(fontSize * scale) * lineHeight * lines + 2;
    final glyphImage = Image.asset(
      glyph,
      width: glyphWidth,
      height: glyphHeight,
      fit: BoxFit.contain,
      color: cs.primary,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    final check = _CheckMark(on: selected, duration: duration);

    final Widget content = row
        ? Padding(
            padding: rowPadding,
            child: Row(
              children: [
                glyphImage,
                const SizedBox(width: rowGap),
                Expanded(
                  child: SizedBox(
                    height: labelBox,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(label, maxLines: lines, style: FitText.scaled(base, scale)),
                    ),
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
                    Center(child: glyphImage),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: labelBox,
                      child: Center(
                        child: Text(
                          label,
                          maxLines: lines,
                          textAlign: TextAlign.center,
                          style: FitText.scaled(base, scale),
                        ),
                      ),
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
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        enabled: onTap != null && !still,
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

/// Tanlangan kartaning burchagidagi ko'k doira ichidagi "✓" (Tezkor advokat
/// va SOS kartalaridagidek): tanlanganda "otilib" chiqadi, olinganda yo'qoladi.
class _CheckMark extends StatelessWidget {
  const _CheckMark({required this.on, required this.duration});

  final bool on;
  final Duration duration;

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
            dimension: DocPresetTile.checkSize,
            child: Icon(AppIcons.check, size: 12, color: cs.onPrimary),
          ),
        ),
      ),
    );
  }
}
