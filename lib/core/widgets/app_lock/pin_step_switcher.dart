import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';

/// PIN-kod qadamlari sarlavhasi almashishi (M14, 560 ms): eskisi 64 pt
/// pastga tushib so'nadi (280 ms, easeInCubic), yangisi tepadan (−18 pt)
/// tushib keladi (`Interval(0.38, 1)`). [reverse] — orqaga qadam: teskari
/// yo'nalishda. Klaviatura joyida qoladi (u bu vidjetdan tashqarida).
class PinStepSwitcher extends StatelessWidget {
  const PinStepSwitcher({super.key, required this.stepKey, required this.child, this.reverse = false});

  final Object stepKey;
  final Widget child;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final reduce = lockReduceMotion(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : LockMotion.step,
      reverseDuration: reduce ? Duration.zero : const Duration(milliseconds: 280),
      // Sarlavha joyi (PinPanel) pastga — nuqtalarga — tekislangan: eskisi ham,
      // yangisi ham pastki cheti bo'yicha turadi.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          for (final p in previous) Positioned(bottom: 0, left: 0, right: 0, child: p),
          ?current,
        ],
      ),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final leaving = animation.status == AnimationStatus.reverse || animation.status == AnimationStatus.dismissed;
          if (leaving) {
            final v = Curves.easeInCubic.transform(1 - animation.value);
            return IgnorePointer(
              child: Opacity(
                opacity: 1 - v,
                child: Transform.translate(offset: Offset(0, (reverse ? -18 : 64) * v), child: child),
              ),
            );
          }
          final v = const Interval(0.38, 1, curve: Curves.easeOutCubic).transform(animation.value);
          return Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset(0, (reverse ? 64 : -18) * (1 - v)), child: child),
          );
        },
      ),
      child: KeyedSubtree(key: ValueKey(stepKey), child: child),
    );
  }
}
