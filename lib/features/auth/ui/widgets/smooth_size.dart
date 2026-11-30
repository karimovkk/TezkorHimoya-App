import 'package:material_ui/material_ui.dart';

/// Bola o'lchami o'zgarsa silliq o'sadi yoki kichrayadi; "Harakatni
/// kamaytirish"da — darhol, animatsiyasiz.
///
/// `AnimatedSize` ning o'zi nol davomiylikda ishlatilmaydi: o'lcham
/// o'zgarganda u o'z joylashuvi ichida qayta joylashuv so'raydi va xato beradi.
class SmoothSize extends StatelessWidget {
  const SmoothSize({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
    this.curve = Curves.easeOutCubic,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(duration: duration, curve: curve, alignment: alignment, child: child);
}
