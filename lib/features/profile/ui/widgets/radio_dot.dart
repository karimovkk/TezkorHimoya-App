import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';

/// Tanlov doirasi: tanlanganda chegarasi ko'k bo'ladi va ichki nuqta
/// yumshoq "sakrab" chiqadi.
class RadioDot extends StatelessWidget {
  const RadioDot({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = motionOf(context, const Duration(milliseconds: 200));
    return AnimatedContainer(
      duration: d,
      curve: Curves.ease,
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? cs.primary : cs.outline, width: 2),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: d,
        curve: Curves.easeOutBack,
        child: DecoratedBox(
          decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 10),
        ),
      ),
    );
  }
}
