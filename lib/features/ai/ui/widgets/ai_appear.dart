import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Suhbatga yangi element qo'shilganda: shaffoflik 0 → 1, pastdan biroz
/// ko'tarilish va yengil kattalashish ([alignment] tomonga).
///
/// [animate] faqat birinchi qurilishda o'qiladi: ekran ochilganda bor
/// bo'lgan elementlar animatsiyasiz chiqadi. "Harakatni kamaytirish" yoqilsa —
/// darhol joyida.
class AiAppear extends StatefulWidget {
  const AiAppear({
    super.key,
    required this.child,
    this.animate = true,
    this.alignment = Alignment.bottomCenter,
  });

  final Widget child;
  final bool animate;
  final Alignment alignment;

  @override
  State<AiAppear> createState() => _AiAppearState();
}

class _AiAppearState extends State<AiAppear> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.animate || reduceMotionOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _t,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 12 * (1 - _t.value)),
            child: Transform.scale(scale: 0.97 + 0.03 * _t.value, alignment: widget.alignment, child: child),
          ),
          child: widget.child,
        ),
      );
}
