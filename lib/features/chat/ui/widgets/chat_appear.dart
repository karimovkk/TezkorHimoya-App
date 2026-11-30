import 'package:material_ui/material_ui.dart';

/// Yangi element paydo bo'lishi: shaffoflik 0 → 1, pastdan biroz ko'tarilish
/// va yengil kattalashish ([alignment] tomonga — pufakcha "dumi").
///
/// [animate] va [delay] faqat birinchi qurilishda o'qiladi: ro'yxatdan chiqib
/// qayta qurilgan element qayta animatsiya qilinmaydi. Bitta controller
/// (kechikish + davomiylik), taymer yo'q. "Harakatni kamaytirish" — darhol.
class ChatAppear extends StatefulWidget {
  const ChatAppear({
    super.key,
    required this.child,
    this.animate = true,
    this.delay = Duration.zero,
    this.alignment = Alignment.bottomCenter,
  });

  final Widget child;
  final bool animate;
  final Duration delay;
  final Alignment alignment;

  @override
  State<ChatAppear> createState() => _ChatAppearState();
}

class _ChatAppearState extends State<ChatAppear> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 260);

  late final AnimationController _c = AnimationController(vsync: this, duration: widget.delay + _duration);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(widget.delay.inMicroseconds / (widget.delay + _duration).inMicroseconds, 1, curve: Curves.easeOutCubic),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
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
            offset: Offset(0, 10 * (1 - _t.value)),
            child: Transform.scale(scale: 0.96 + 0.04 * _t.value, alignment: widget.alignment, child: child),
          ),
          child: widget.child,
        ),
      );
}
