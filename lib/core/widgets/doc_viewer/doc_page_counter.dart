import 'package:material_ui/material_ui.dart';

/// Varaqlar ustida suzib turadigan "1 / 2" (faqat varaqli manba — PDF; matnli
/// hujjatda sanoq almashtirgichning ichida). Ekran o'quvchiga jonli hudud.
class DocPageCounter extends StatelessWidget {
  const DocPageCounter({super.key, required this.text, this.semanticsLabel});

  final String text;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Semantics(
        liveRegion: true,
        label: semanticsLabel,
        excludeSemantics: semanticsLabel != null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: cs.inverseSurface.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(
              text,
              style: theme.textTheme.labelLarge?.copyWith(color: cs.onInverseSurface, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
