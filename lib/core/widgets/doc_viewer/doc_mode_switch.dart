import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Pastda suzib turadigan "Varaq · 1/2 | O'qish" almashtirgichi: oq kapsula
/// (qorong'ida — to'q, chegarali), tanlangani — brend ko'ki va oq yozuv.
/// Har segment 48 pt (bosish maydoni). Yozuvlar kesilmaydi: joy yetmasa
/// avval belgilar olib tashlanadi, keyin shrift 0,7 gacha kichrayadi; tizim
/// matni ×1,3 dan oshmaydi (suzuvchi boshqaruv).
class DocModeSwitch extends StatelessWidget {
  const DocModeSwitch({
    super.key,
    required this.reading,
    required this.pagesLabel,
    required this.readingLabel,
    required this.onChanged,
    this.semanticLabel,
  });

  /// "O'qish" tanlangan.
  final bool reading;
  final String pagesLabel;
  final String readingLabel;

  /// true — "O'qish", false — "Varaq".
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  /// Kapsula balandligi va har segmentning bosish maydoni (≥ 48 pt).
  static const segmentHeight = 48.0;

  /// Segment ichidagi chet (bosish maydoniga kiradi) — ko'rinadigan tabletka 42 pt.
  static const _inset = 3.0;
  static const _hPad = 14.0;
  static const _icon = 17.0;
  static const _iconGap = 6.0;
  static const _minScale = 0.7;
  static const _style = TextStyle(
    fontFamily: AppText.display,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
  );

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Builder(builder: (context) => LayoutBuilder(builder: (context, c) => _build(context, c.maxWidth))),
    );
  }

  Widget _build(BuildContext context, double maxWidth) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final base = DefaultTextStyle.of(context).style.merge(_style);
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String s) {
      final p = TextPainter(
        text: TextSpan(text: s, style: base),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = p.width;
      p.dispose();
      return w;
    }

    final labels = [pagesLabel, readingLabel];
    final widths = labels.map(measure).toList();
    final text = widths.fold<double>(0, (a, b) => a + b);
    final frame = labels.length * 2 * (_inset + _hPad) + 2;
    final iconRoom = labels.length * (_icon + _iconGap);
    final icons = maxWidth.isInfinite || frame + iconRoom + text <= maxWidth;
    var k = 1.0;
    if (!icons && maxWidth.isFinite && frame + text > maxWidth && text > 0) {
      k = math.max(_minScale, (maxWidth - frame) / text);
    }
    final style = FitText.scaled(base, k);
    final duration = motionDurationOf(context, const Duration(milliseconds: 220));

    Widget segment(int i, IconData icon) {
      final on = (i == 1) == reading;
      final fg = on ? cs.onPrimary : cs.onSurface;
      return MergeSemantics(
        child: Semantics(
          button: true,
          selected: on,
          inMutuallyExclusiveGroup: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: on
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onChanged(i == 1);
                  },
            // Bosish maydoni — kapsulaning to'liq balandligi (48 pt), tabletka ichida.
            child: Padding(
              padding: const EdgeInsets.all(_inset),
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: segmentHeight - 2 * _inset),
                padding: const EdgeInsets.symmetric(horizontal: _hPad),
                decoration: BoxDecoration(
                  color: on ? AppColors.brandBlue : AppColors.brandBlue.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(segmentHeight / 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icons) ...[
                      Icon(icon, size: _icon, color: on ? cs.onPrimary : cs.onSurfaceVariant),
                      const SizedBox(width: _iconGap),
                    ],
                    Text(labels[i], maxLines: 1, softWrap: false, style: style.copyWith(color: fg)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : cs.surface,
          borderRadius: BorderRadius.circular(segmentHeight / 2),
          border: dark ? Border.all(color: cs.outlineVariant) : null,
          boxShadow: dark
              ? null
              : [
                  BoxShadow(color: cs.shadow.withValues(alpha: 0.12), blurRadius: 18, offset: const Offset(0, 6)),
                  BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 2, offset: const Offset(0, 1)),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [segment(0, AppIcons.document), segment(1, AppIcons.book)],
        ),
      ),
    );
  }
}
