import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Paydo bo'lish animatsiyasi: shaffoflik 0 → 1 va [offset] px pastdan joyiga.
///
/// [delay] — ketma-ket chiqish uchun kechikish. Timer ishlatilmaydi: bitta
/// controller (kechikish + davomiylik), shuning uchun testlarda ham toza
/// tugaydi. "Harakatni kamaytirish" yoqilsa (Android ham, iOS ham) — darhol
/// joyida.
///
/// Faqat sahifa ochilganda (ro'yxat boshida turganda) chiqadi. Ro'yxat
/// surilgan paytda yaratilgan element — ekrandan chiqib, surib qaytarilganda
/// qayta qurilgan bo'lim yoki pastroqdagi yangi qator — darhol joyida
/// (2026-11-21, iPhone 11 Pro: tepaga qaytganda bo'limlar qayta "so'nib
/// chiqardi", pastdagilar kechikish bilan bo'sh turardi va surish qotardi —
/// har biri surish paytida alohida shaffoflik qatlami).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 380),
    this.offset = 12,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.delay + widget.duration);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay.inMicroseconds / (widget.delay + widget.duration).inMicroseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context) || _builtWhileScrolled(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  /// Ichma-ich surish maydonlaridan (ko'pi bilan 3 ta) biri boshidan surilgan:
  /// element sahifa ochilishida emas, surish paytida yaratilmoqda. Bog'liqlik
  /// qo'shilmaydi (surish holati faqat shu lahzada o'qiladi).
  static bool _builtWhileScrolled(BuildContext context) {
    var scrollable = context.findAncestorStateOfType<ScrollableState>();
    for (var i = 0; i < 3 && scrollable != null; i++) {
      final p = scrollable.position;
      if (p.hasPixels && p.hasContentDimensions && (p.pixels - p.minScrollExtent).abs() > 0.5) return true;
      scrollable = scrollable.context.findAncestorStateOfType<ScrollableState>();
    }
    return false;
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
      builder: (context, child) => Transform.translate(offset: Offset(0, widget.offset * (1 - _t.value)), child: child),
      child: widget.child,
    ),
  );
}
