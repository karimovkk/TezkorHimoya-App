import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Xabarni chapga surib javob berish (Telegram'dagidek, 2026-11-26): pufakcha barmoqqa ergashadi,
/// o'ng chetda javob belgisi kattalashib chiqadi; [threshold] dan o'tganda tebranish, qo'yib
/// yuborilsa — [onReply]. Pufakcha prujina bilan joyiga qaytadi. [onReply] null — surilmaydi.
class ChatSwipeReply extends StatefulWidget {
  const ChatSwipeReply({super.key, required this.child, this.onReply});

  final Widget child;
  final VoidCallback? onReply;

  static const threshold = 56.0;
  static const maxShift = 80.0;

  @override
  State<ChatSwipeReply> createState() => _ChatSwipeReplyState();
}

class _ChatSwipeReplyState extends State<ChatSwipeReply> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, lowerBound: 0, upperBound: 1e3);
  bool _armed = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails d) {
    final raw = _c.value - d.primaryDelta!;
    // Chegaradan keyin qarshilik.
    _c.value = math
        .max(0, raw > ChatSwipeReply.threshold ? _c.value - d.primaryDelta! * 0.4 : raw)
        .clamp(0, ChatSwipeReply.maxShift)
        .toDouble();
    final armed = _c.value >= ChatSwipeReply.threshold;
    if (armed != _armed) {
      setState(() => _armed = armed);
      if (armed) HapticFeedback.lightImpact();
    }
  }

  void _end([DragEndDetails? _]) {
    final fire = _armed;
    _armed = false;
    if (reduceMotionOf(context)) {
      _c.value = 0;
    } else {
      _c.animateTo(0, duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack);
    }
    if (fire) widget.onReply?.call();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onReply == null) return widget.child;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _update,
      onHorizontalDragEnd: _end,
      onHorizontalDragCancel: _end,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final v = _c.value;
          final t = (v / ChatSwipeReply.threshold).clamp(0.0, 1.0);
          return Stack(
            alignment: Alignment.centerRight,
            children: [
              if (v > 0)
                Positioned(
                  right: 4,
                  child: Opacity(
                    opacity: t,
                    child: Transform.scale(
                      scale: 0.5 + 0.5 * t + (_armed ? 0.1 : 0),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cs.surfaceContainerHighest.withValues(alpha: 0.9),
                        ),
                        child: Icon(AppIcons.reply, size: 18, color: cs.primary),
                      ),
                    ),
                  ),
                ),
              Transform.translate(offset: Offset(-v, 0), child: child),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}
