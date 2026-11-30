import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// O'lcham o'zgarishini silliq ko'rsatadi ([AnimatedSize]); "Harakatni
/// kamaytirish"da ([reduceMotionOf]) yoki [duration] nol bo'lsa — bolaning
/// o'zi, o'lcham darhol.
///
/// Sababi (2026-11-23 tekshiruvi): [AnimatedSize] ga `Duration.zero` berilib,
/// bola o'lchami o'zgarsa, debug'da FlutterError chiqadi ("A RenderAnimatedSize
/// was mutated in its own performLayout implementation"). Shuning uchun
/// `AnimatedSize(duration: motionDurationOf(...))` o'rniga shu vidjet.
class MotionSize extends StatelessWidget {
  const MotionSize({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
    this.curve = Curves.easeOutCubic,
    this.alignment = Alignment.topCenter,
    this.clipBehavior = Clip.hardEdge,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    if (duration == Duration.zero || reduceMotionOf(context)) return child;
    return AnimatedSize(
      duration: duration,
      curve: curve,
      alignment: alignment,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
}
