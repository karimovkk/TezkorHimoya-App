import 'package:material_ui/material_ui.dart';

/// Iqtibos (qonun moddasidan so'zma-so'z parcha): och fon, chap tomonida
/// ko'k chiziq, burchaklari yumaloq.
class AiQuoteBox extends StatelessWidget {
  const AiQuoteBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
            border: Border(left: BorderSide(color: cs.primary.withValues(alpha: 0.55), width: 3)),
          ),
          child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 8), child: child),
        ),
      ),
    );
  }
}
