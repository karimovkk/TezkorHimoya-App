import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// "Tungi" AI sahifasidagi qum halqasining joyi (2026-11-17, mijozning AI
/// sahifasi; 2026-11-24 dan advokat/yuristning TH AI sahifasi ham): halqa
/// maydoni ekran balandligining ~46 % i, halqa radiusi kenglikka qarab (past
/// ekranda — yotqizilgan telefon, kichik iPhone — maydonga sig'adi).
@immutable
class AiOrbGeometry {
  const AiOrbGeometry({required this.top, required this.height, required this.radius, required this.center});

  /// [media] — sahifaning tashqi o'lchami (Scaffold'dan tashqarida o'qilgan).
  factory AiOrbGeometry.of(MediaQueryData media) {
    final width = media.size.width;
    final height = (media.size.height * 0.46).clamp(260.0, 440.0).toDouble();
    return AiOrbGeometry(
      top: media.padding.top + kToolbarHeight,
      height: height,
      radius: math.min(math.max(width * 0.33, 100.0), height * 0.36),
      center: Offset(width / 2, height * 0.5),
    );
  }

  /// Sarlavha (tizim paneli bilan) balandligi — ro'yxat shundan boshlanadi.
  final double top;

  /// Halqa maydonining balandligi (ro'yxatning birinchi bo'lagi).
  final double height;

  /// Halqa radiusi.
  final double radius;

  /// Halqa markazi — maydon ichida.
  final Offset center;

  /// Halqa ichidagi salom joyi.
  Rect get greetingRect => Rect.fromCircle(center: center, radius: radius * 0.72);
}

/// Ro'yxatdagi halqa maydoni: joyni egallaydi va halqa ichida salom
/// ([AiOrbGreeting]) — qum sochilganda ([presence] tushadi) so'nadi, halqa
/// qaytgach chiqadi; halqa birinchi yig'ilguncha ([ready] false) ko'rinmaydi.
/// Qumning o'zi — sahifa ustidagi qatlamda (`AiParticleOrb`).
class AiOrbSlot extends StatelessWidget {
  const AiOrbSlot({
    super.key,
    required this.geometry,
    required this.presence,
    required this.ready,
    required this.appear,
    required this.title,
    required this.text,
    this.maxTextScale,
  });

  final AiOrbGeometry geometry;
  final ValueListenable<double> presence;
  final bool ready;

  /// Paydo bo'lish davomiyligi ("Harakatni kamaytirish"da — 0).
  final Duration appear;
  final String title;
  final String text;

  /// Salom matnining kattaligi chegarasi (null — cheklanmaydi). Halqa o'lchami
  /// o'zgarmas — juda katta matnda so'z o'rtasidan bo'linmasin (TH AI — 1,3).
  final double? maxTextScale;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: geometry.height,
    child: Stack(
      children: [
        Positioned.fromRect(
          rect: geometry.greetingRect,
          child: ValueListenableBuilder<double>(
            valueListenable: presence,
            // Qum sochilganda salom so'nadi, halqa qaytgach — chiqadi.
            builder: (context, presence, child) {
              final k = ((presence - 0.55) / 0.4).clamp(0.0, 1.0);
              final e = k * k * (3 - 2 * k);
              return Opacity(
                opacity: e,
                child: Transform.scale(scale: 0.94 + 0.06 * e, child: child),
              );
            },
            child: AnimatedOpacity(
              opacity: ready ? 1 : 0,
              duration: appear,
              child: AnimatedScale(
                scale: ready ? 1 : 0.92,
                duration: appear,
                curve: Curves.easeOutCubic,
                child: maxTextScale == null
                    ? AiOrbGreeting(title: title, text: text)
                    : MediaQuery.withClampedTextScaling(
                        maxScaleFactor: maxTextScale!,
                        child: AiOrbGreeting(title: title, text: text),
                      ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Halqa ichidagi salom: brend belgisi ("TH AI", logodagi shrift — Onest) va
/// katta savol.
class AiOrbGreeting extends StatelessWidget {
  const AiOrbGreeting({super.key, required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title.toUpperCase(),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: on.withValues(alpha: 0.85),
                  letterSpacing: 2.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(color: on, fontWeight: FontWeight.w700, height: 1.15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sahifa foni: "tungi" ko'k gradient (tepada deyarli qora-ko'k, pastga qarab
/// brend ko'kiga moyil — [AppColors.aiNight]).
class AiNightBackdrop extends StatelessWidget {
  const AiNightBackdrop({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: AppColors.aiNight(Theme.of(context).colorScheme),
      ),
    ),
  );
}

/// Ro'yxat pastdagi savol maydoni ostida yumshoq so'nadi: sahifaning pastki
/// rangiga o'tuvchi gradient ([shown] — paydo bo'lishi bilan). Bosishlarni
/// o'tkazadi.
class AiNightBottomFade extends StatelessWidget {
  const AiNightBottomFade({super.key, required this.shown, required this.duration});

  final bool shown;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final last = AppColors.aiNight(Theme.of(context).colorScheme).last;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: duration,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [last.withValues(alpha: 0), last],
              stops: const [0, 0.55],
            ),
          ),
        ),
      ),
    );
  }
}
