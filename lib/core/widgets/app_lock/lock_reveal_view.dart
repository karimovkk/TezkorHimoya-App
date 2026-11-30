import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_lock/intro_replica.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';

/// Sovuq ochilish (M10): kirish animatsiyasining oxirgi kadri ([IntroReplica])
/// ustida qalqon markazidan doira kengayib, qulf panelini ochadi (560 ms);
/// panel ichidagi belgi aynan splash'dagi qalqon ustida turadi va o'z joyiga
/// suzib boradi ([child] — `LockScreen`, `LockEntrance.cold` bilan). Status bar
/// doira yarmiga yetganda oqaradi. Doira to'lgach nusxa olib tashlanadi.
///
/// [progress] — butun ochilish (0..1, [LockMotion.revealTotal]); ko'rinish
/// testlari uni qo'lda beradi.
class LockRevealView extends StatelessWidget {
  const LockRevealView({super.key, required this.progress, required this.child});

  final Animation<double> progress;
  final Widget child;

  static const _circleEnd = 560 / 1100;

  /// [t] (butun ochilish) → doira (0..1).
  static double circleOf(double t) => Curves.easeInOutCubic.transform((t / _circleEnd).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final center = introMarkRect(mq).center;
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final c = circleOf(progress.value);
        final done = c >= 1;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: c >= 0.5 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Joy saqlanadi (panel holati yo'qolmasin) — nusxa doira to'lguncha.
              if (done) const SizedBox.shrink() else const IntroReplica(),
              ClipPath(
                clipper: _CircleClipper(center: center, fraction: done ? 1.5 : c),
                clipBehavior: done ? Clip.none : Clip.antiAlias,
                child: child,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper({required this.center, required this.fraction});

  final Offset center;
  final double fraction;

  @override
  Path getClip(Size size) {
    double d(Offset p) => (p - center).distance;
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map(d).reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: center, radius: far * fraction));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.fraction != fraction || old.center != center;
}
