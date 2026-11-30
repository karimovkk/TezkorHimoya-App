import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';

/// Bosib turib yozish holati: barmoq siljishi (chapga — manfiy [dx], tepaga — manfiy [dy]).
@immutable
class VoiceHold {
  const VoiceHold({this.dx = 0, this.dy = 0});

  final double dx;
  final double dy;

  /// Chapga surib bekor qilish chegarasi va tepaga surib qulflash chegarasi.
  static const cancelAt = 110.0;
  static const lockAt = 90.0;

  double get cancelProgress => (-dx / cancelAt).clamp(0.0, 1.0);
  double get lockProgress => (-dy / lockAt).clamp(0.0, 1.0);
}

/// Yozish maydoni o'rnidagi qator (bosib turilganda, Telegram'dagidek): chapda miltillovchi qizil
/// nuqta va vaqt, o'rtada "‹ Bekor qilish uchun suring" — barmoq chapga surilgan sari u ham
/// chapga siljiydi va so'nadi. O'ngda katta doira uchun joy qoldiriladi.
class ChatVoiceHoldStrip extends ConsumerWidget {
  const ChatVoiceHoldStrip({super.key, required this.hold});

  final ValueListenable<VoiceHold?> hold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final elapsed = ref.watch(voiceRecorderProvider.select((s) => s.elapsed));
    final mm = elapsed.inMinutes.toString();
    final ss = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    final cs10 = ((elapsed.inMilliseconds % 1000) ~/ 100).toString();
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: 18),
          const _BlinkDot(),
          const SizedBox(width: 10),
          Text(
            '$mm:$ss,$cs10',
            style: theme.textTheme.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          Expanded(
            child: ValueListenableBuilder<VoiceHold?>(
              valueListenable: hold,
              builder: (context, h, child) {
                final p = h?.cancelProgress ?? 0;
                return Opacity(
                  opacity: (1 - p * 1.3).clamp(0.0, 1.0),
                  child: Transform.translate(offset: Offset(math.min(0, h?.dx ?? 0) * 0.6, 0), child: child),
                );
              },
              child: _SlideHint(label: l.chatVoiceSlideCancel, color: cs.onSurfaceVariant),
            ),
          ),
          // Katta doira shu joy ustida turadi.
          const SizedBox(width: 72),
        ],
      ),
    );
  }
}

/// "‹ Bekor qilish uchun suring" — o'q yengil chapga "chaqiradi".
class _SlideHint extends StatefulWidget {
  const _SlideHint({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  State<_SlideHint> createState() => _SlideHintState();
}

class _SlideHintState extends State<_SlideHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      unawaited(_c.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: widget.color);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.translate(
            offset: Offset(-4 * Curves.easeInOut.transform(_c.value), 0),
            child: Icon(AppIcons.chevronLeft, size: 18, color: widget.color),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(widget.label, maxLines: 1, style: style),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlinkDot extends StatefulWidget {
  const _BlinkDot();

  @override
  State<_BlinkDot> createState() => _BlinkDotState();
}

class _BlinkDotState extends State<_BlinkDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating) {
      unawaited(_c.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FadeTransition(
      opacity: Tween(begin: 0.25, end: 1.0).animate(_c),
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: cs.error, shape: BoxShape.circle),
      ),
    );
  }
}

/// Ekran ustidagi qatlam (bosib turilganda): mikrofon o'rnida katta ko'k doira (ovoz balandligiga
/// qarab atrofida "nafas oladigan" halqa) barmoqqa ergashadi; tepasida qulf kapsulasi — barmoq
/// tepaga surilgan sari qulf yopiladi va kapsula qisqaradi.
class ChatVoiceHoldOverlay extends ConsumerWidget {
  const ChatVoiceHoldOverlay({super.key, required this.anchor, required this.hold});

  /// Mikrofon tugmasining ekrandagi joyi.
  final Rect anchor;
  final ValueListenable<VoiceHold?> hold;

  static const radius = 44.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final levels = ref.watch(voiceRecorderProvider.select((s) => s.levels));
    final level = levels.isEmpty ? 0.0 : levels.last.clamp(0.0, 1.0);
    final reduce = reduceMotionOf(context);
    return IgnorePointer(
      child: ValueListenableBuilder<VoiceHold?>(
        valueListenable: hold,
        builder: (context, h, _) {
          if (h == null) return const SizedBox.shrink();
          final c = anchor.center;
          final x = c.dx + math.min(0, h.dx);
          final y = c.dy + math.min(0, h.dy) * 0.5;
          final halo = radius + (reduce ? 8 : 10 + level * 34);
          final lockP = h.lockProgress;
          final pillHeight = 96 - 36 * lockP;
          return Stack(
            children: [
              // Qulf kapsulasi.
              Positioned(
                left: c.dx - 22,
                top: c.dy - radius - 24 - pillHeight - 30 * lockP,
                child: Container(
                  width: 44,
                  height: pillHeight,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(lockP >= 1 ? AppIcons.lockFill : AppIcons.lock, size: 22, color: cs.onSurfaceVariant),
                      if (pillHeight > 70) ...[const SizedBox(height: 8), _ChevronUp(color: cs.onSurfaceVariant)],
                    ],
                  ),
                ),
              ),
              // Halqa va doira.
              Positioned(
                left: x - halo,
                top: y - halo,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  width: halo * 2,
                  height: halo * 2,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.18)),
                ),
              ),
              Positioned(
                left: x - radius,
                top: y - radius,
                child: Container(
                  width: radius * 2,
                  height: radius * 2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.lerp(cs.primary, cs.error, h.cancelProgress * 0.8),
                  ),
                  child: Icon(
                    h.cancelProgress >= 0.7 ? AppIcons.delete : AppIcons.micFill,
                    color: cs.onPrimary,
                    size: 34,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChevronUp extends StatefulWidget {
  const _ChevronUp({required this.color});

  final Color color;

  @override
  State<_ChevronUp> createState() => _ChevronUpState();
}

class _ChevronUpState extends State<_ChevronUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reduceMotionOf(context) && !_c.isAnimating) unawaited(_c.repeat(reverse: true));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) =>
        Transform.translate(offset: Offset(0, -5 * Curves.easeInOut.transform(_c.value)), child: child),
    child: Icon(AppIcons.collapseUp, size: 18, color: widget.color),
  );
}
