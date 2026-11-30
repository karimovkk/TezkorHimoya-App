import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// "Yozmoqda" belgisi: uch nuqta navbat bilan ko'tarilib tushadi. Faqat javob
/// kutilayotganda ekranda turadi; ustida sahifa bo'lsa (`TickerMode`) — kadr
/// so'ralmaydi; "Harakatni kamaytirish"da — harakatsiz.
class LawyerAiTypingDots extends StatefulWidget {
  const LawyerAiTypingDots({super.key, this.size = 7});

  final double size;

  @override
  State<LawyerAiTypingDots> createState() => _LawyerAiTypingDotsState();
}

class _LawyerAiTypingDotsState extends State<LawyerAiTypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final s = widget.size;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[if (i > 0) SizedBox(width: s * 0.6), _dot(i, color, s)],
          ],
        ),
      ),
    );
  }

  Widget _dot(int i, Color color, double s) {
    // Har nuqta o'z navbatida: to'lqin sikl boshidan 0,16 siljigan.
    final t = (_c.value - i * 0.16) % 1.0;
    final wave = _c.isAnimating && t < 0.5 ? math.sin(t / 0.5 * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -s * 0.5 * wave),
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.35 + 0.65 * wave),
        ),
      ),
    );
  }
}
