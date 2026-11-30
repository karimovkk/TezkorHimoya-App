import 'package:material_ui/material_ui.dart';

/// "Natijalarim" → Reyting: oddiy gorizontal chiziq (egasi qoidasi — plitka va
/// rangli o'lchagich emas): och kulrang fon, bitta brend ko'ki bilan
/// to'ldirilgan qism ([value] 0..1). Baho taqsimoti va reyting omillari shu
/// chiziq bilan. Harakatsiz — tinch turganda kadr yo'q.
class ResultsBar extends StatelessWidget {
  const ResultsBar({super.key, required this.value, this.height = 6});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: dark ? cs.surfaceContainerHighest : cs.surfaceContainer),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.isNaN ? 0 : value.clamp(0.0, 1.0),
              child: ColoredBox(color: cs.primary),
            ),
          ],
        ),
      ),
    );
  }
}
