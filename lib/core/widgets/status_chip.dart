import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Holat belgisi (buyurtma, so'rov, hujjat holatlari).
///
/// [wrap] — yozuv sig'masa keyingi qatorga o'tadi ("…" bilan kesilmaydi; tor
/// ekran va katta matn uchun). [colors] — ohang o'rniga aniq fon va yozuv
/// rangi (masalan, "bajarildi" — to'q yozuv).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = AppTone.neutral,
    this.icon,
    this.wrap = false,
    this.colors,
  });

  final String label;
  final AppTone tone;
  final IconData? icon;
  final bool wrap;
  final (Color background, Color foreground)? colors;

  static const _padding = 10.0;
  static const _iconSize = 14.0;
  static const _iconGap = 4.0;

  static TextStyle? _style(BuildContext context) => Theme.of(context).textTheme.labelMedium;

  /// Bir qatordagi eni (yonidagi narsalar bilan bir qatorga sig'ishini oldindan bilish uchun).
  static double widthOf(BuildContext context, String label, {bool icon = false}) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: _style(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + 2 * _padding + (icon ? _iconSize + _iconGap : 0);
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colors ?? tone.colors(Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _padding, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: _iconSize, color: fg), const SizedBox(width: _iconGap)],
          Flexible(
            child: Text(
              label,
              maxLines: wrap ? null : 1,
              overflow: wrap ? null : TextOverflow.ellipsis,
              style: _style(context)?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
