import 'package:material_ui/material_ui.dart';

/// Qadam almashish animatsiyasi (foydalanuvchi so'rovi, 2026-11-14).
///
/// - **Oldinga:** eski qadam pastga tushib, xiralashib yo'qoladi. Yangisi
///   biroz kechikib o'z joyida paydo bo'ladi: ustidan ozgina tushib keladi.
/// - **Orqaga:** teskarisi. Eski qadam yuqoriga ketadi, yangisi pastdan
///   ko'tariladi.
/// - Chiqib ketayotgan qadam bosilmaydi.
/// - "Harakatni kamaytirish" yoqilgan bo'lsa, qadam animatsiyasiz almashadi.
///
/// [stepKey] har o'tishda yangi bo'lishi kerak. Shunda bir qadamga tez
/// qaytilganda ham eski va yangi nusxa bir-biridan ajraladi.
class StepSwitcher extends StatelessWidget {
  const StepSwitcher({super.key, required this.stepKey, required this.forward, required this.child});

  final Object stepKey;

  /// Oxirgi o'tish yo'nalishi.
  final bool forward;
  final Widget child;

  static const _inDuration = Duration(milliseconds: 560);
  static const _outDuration = Duration(milliseconds: 280);

  /// Yangi qadam eskisi deyarli ketgach chiqa boshlaydi.
  static const _enter = Interval(0.38, 1, curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final current = ValueKey<Object>(stepKey);
    final forward = this.forward;
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : _inDuration,
      reverseDuration: reduce ? Duration.zero : _outDuration,
      layoutBuilder: (currentChild, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, ?currentChild],
      ),
      transitionBuilder: (child, animation) {
        final incoming = child.key == current;
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final double opacity;
            final double dy;
            if (incoming) {
              final t = _enter.transform(animation.value);
              opacity = t;
              dy = (forward ? -18 : 22) * (1 - t);
            } else {
              // Chiqayotgan qadam: animatsiya 1 → 0.
              final t = Curves.easeInCubic.transform(1 - animation.value);
              opacity = 1 - t;
              dy = (forward ? 64 : -40) * t;
            }
            // Tuzilma ikkala holatda bir xil: qadam holati (maydonlar) saqlanadi.
            return IgnorePointer(
              ignoring: !incoming,
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.translate(offset: Offset(0, dy), child: child),
              ),
            );
          },
        );
      },
      child: KeyedSubtree(key: current, child: child),
    );
  }
}
