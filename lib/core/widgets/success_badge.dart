import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/state_shape.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_accents.dart';

/// Muvaffaqiyat belgisi — holat belgilari ([IconBadge]) oilasida (2026-11-19:
/// och doira ichidagi ingichka belgi yoqmadi): fonsiz, yashil yaxlit doira
/// kattalashib chiqadi, ichida "✓" o'yilib chizilib boradi, atrofida qisqa
/// nurlar bir marta tarqaladi (≈0,9 s). So'ng aynan shu ko'rinishdagi jonli
/// `IconBadge` (`duoCheckCircle`) ga o'tadi — umumiy "urish" bilan yengil
/// "otiladi" (sakrashsiz almashadi).
///
/// "Harakatni kamaytirish" — tayyor, harakatsiz belgi.
class SuccessBadge extends StatefulWidget {
  const SuccessBadge({super.key, this.size = 88, this.debugProgress});

  /// Joy o'lchami (doira — uning [IconBadge.glyphFraction] qismi).
  final double size;

  /// Faqat testlar va ko'rinish (`test_preview/`) uchun: "chizilish"ning aynan
  /// shu lahzasi (0..1; 1 — tayyor belgi), taymersiz.
  final double? debugProgress;

  @override
  State<SuccessBadge> createState() => _SuccessBadgeState();
}

class _SuccessBadgeState extends State<SuccessBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..addStatusListener(_onStatus);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.debugProgress != null || MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) setState(() {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.tertiary;
    final frozen = widget.debugProgress;
    if (frozen == null ? _c.isCompleted : frozen >= 1) {
      return IconBadge(
        icon: AppIcons.duoCheckCircle,
        color: color,
        size: widget.size,
        popIn: false,
        debugPhase: frozen == null ? null : 0,
      );
    }
    return Semantics(
      excludeSemantics: true,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: widget.size,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _DrawOnPainter(progress: frozen == null ? _c : AlwaysStoppedAnimation(frozen), color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bir martalik "tayyor!": doira kattalashadi, "✓" o'yilib chiziladi, nurlar
/// tarqaladi. Oxirgi kadri — `IconBadge` ning tinch holati bilan aynan bir xil.
class _DrawOnPainter extends CustomPainter {
  _DrawOnPainter({required this.progress, required this.color}) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (s <= 0) return;
    final t = progress.value;
    final c = size.center(Offset.zero);
    final side = s * IconBadge.glyphFraction;
    final box = Rect.fromCenter(center: c, width: side, height: side);
    final grow = 0.6 + 0.4 * Curves.easeOutBack.transform((t / 0.5).clamp(0.0, 1.0));
    final alpha = Curves.easeOut.transform((t / 0.2).clamp(0.0, 1.0));
    final check = Curves.easeOutCubic.transform(((t - 0.35) / 0.5).clamp(0.0, 1.0));
    final ink = color.withValues(alpha: 1);

    canvas.saveLayer((Offset.zero & size).inflate(s * 0.3), Paint()..color = Color.fromRGBO(0, 0, 0, color.a * alpha));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(grow);
    canvas.translate(-c.dx, -c.dy);
    StateShape.checkCircle.paint(canvas, box, ink, check: check);
    canvas.restore();
    StateAccents.burst(canvas, c, side / 2, s, ((t - 0.3) / 0.65).clamp(0.0, 1.0), ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DrawOnPainter old) => old.color != color || old.progress != progress;
}
