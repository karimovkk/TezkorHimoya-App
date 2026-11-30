import 'package:material_ui/material_ui.dart';

/// Guruh ostidagi kichik izoh (iOS sozlamalaridagi kabi).
class Footnote extends StatelessWidget {
  const Footnote(this.text, {super.key, this.textAlign = TextAlign.start});

  final String text;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        text,
        textAlign: textAlign,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
      ),
    );
  }
}
