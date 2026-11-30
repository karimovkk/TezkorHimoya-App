import 'package:material_ui/material_ui.dart';

/// Tugma atrofida bir necha marta ([times]) tarqalib so'nuvchi halqa —
/// e'tiborni tortadi va to'xtaydi (cheksiz emas). "Harakatni kamaytirish"
/// yoqilsa — halqasiz.
class SosPulseRing extends StatefulWidget {
  const SosPulseRing({super.key, required this.child, required this.size, this.color, this.times = 3});

  final Widget child;
  final double size;

  /// Halqa rangi (standart `primary`).
  final Color? color;
  final int times;

  @override
  State<SosPulseRing> createState() => _SosPulseRingState();
}

class _SosPulseRingState extends State<SosPulseRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.times > 0 && !MediaQuery.disableAnimationsOf(context)) _c.repeat(count: widget.times);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_c.value);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (_c.isAnimating)
                Transform.scale(
                  scale: 1 + 0.45 * t,
                  child: SizedBox.expand(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: color.withValues(alpha: 0.5 * (1 - t)), width: 2),
                      ),
                    ),
                  ),
                ),
              child!,
            ],
          );
        },
      ),
    );
  }
}
