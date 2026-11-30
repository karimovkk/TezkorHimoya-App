import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// To'liq ekrandagi sahifaning pastki paneli (CamScanner'dagi asboblar):
/// teng kenglikdagi belgi va nom tugmalari (≥ 56 pt), tanlangani ko'k,
/// "O'chirish" — qizil. Nom kesilmaydi va so'z bo'linmaydi (5 ta asbob
/// 320 pt ga sig'ishi uchun panel matni ×1,3 dan oshmaydi — kerak bo'lsa
/// nom kichrayadi; tizimdagi pastki menyular kabi).
class ScanPreviewBar extends StatelessWidget {
  const ScanPreviewBar({super.key, required this.actions, this.color});

  final List<ScanPreviewAction> actions;

  /// Fon (standart — "stol" rangi).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ColoredBox(
      color: color ?? DocPalette.desk(cs),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: LayoutBuilder(
              builder: (context, c) {
                // Hamma nom bitta o'lchamda: eng uzuni o'z katagiga sig'adigan koeffitsient.
                final cell = c.maxWidth / actions.length - ScanPreviewAction.labelPad * 2;
                final style = ScanPreviewAction.labelStyle(Theme.of(context));
                final painter = TextPainter(
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                );
                var k = 1.0;
                for (final a in actions) {
                  painter
                    ..text = TextSpan(text: a.label, style: style)
                    ..layout();
                  if (painter.width > cell) k = math.min(k, cell / painter.width);
                }
                painter.dispose();
                return _LabelScale(
                  scale: math.max(0.4, k * 0.98),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final a in actions) Expanded(child: a)],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class ScanPreviewAction extends StatelessWidget {
  const ScanPreviewAction({
    super.key,
    this.icon,
    this.glyph,
    required this.label,
    required this.onPressed,
    this.destructive = false,
    this.selected = false,
  }) : assert(icon != null || glyph != null);

  /// Nom atrofidagi joy (har tomondan).
  static const labelPad = 4.0;

  /// Nom uslubi (o'lchash va chizish uchun bitta).
  static TextStyle labelStyle(ThemeData theme) => theme.textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w600);

  final IconData? icon;

  /// Belgi o'rnida o'z rasmi (rang beriladi) — [icon] bo'lmasa.
  final Widget Function(Color color, double size)? glyph;
  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  /// Asbob ochiq (masalan, filtrlar paneli) — ko'k, ostida och ko'k fon.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = onPressed == null
        ? cs.onSurfaceVariant.withValues(alpha: 0.5)
        : (destructive ? cs.error : (selected ? cs.primary : cs.onSurface));
    final reduce = reduceMotionOf(context);
    final g = glyph;
    return PressScale(
      enabled: onPressed != null,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: labelPad, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: selected ? cs.primary.withValues(alpha: 0.12) : cs.primary.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: g != null ? g(color, 24) : Icon(icon, size: 24, color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: FitText.scaled(labelStyle(theme), _LabelScale.of(context)).copyWith(color: color),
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

/// Paneldagi hamma nom uchun umumiy shrift koeffitsienti.
class _LabelScale extends InheritedWidget {
  const _LabelScale({required this.scale, required super.child});

  final double scale;

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_LabelScale>()?.scale ?? 1;

  @override
  bool updateShouldNotify(_LabelScale old) => old.scale != scale;
}
