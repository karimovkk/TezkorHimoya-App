import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_entry_controller.dart';

/// PIN-kod nuqtalari (4 × 14 pt, oralig'i 20 pt) yoki kutish taymeri (M9).
///
/// - bo'sh — oq halqa (75 %), to'lgan — oq doira (M2: 0,55 → 1, "sakrab"),
///   o'chirilgan — kichrayib so'nadi (M3);
/// - noto'g'ri — marjon doiralar va silkinish (M6), so'ng halqaga qaytadi (M7);
/// - tekshiruv 350 ms dan uzoq — nuqtalar bo'ylab to'lqin (M5), to'xtaganda
///   silliq joyiga qaytadi;
/// - [cooldown] berilsa — nuqtalar o'rnida taymer ("00:30").
///
/// Ekran o'quvchi uchun bitta jonli tugun: "PIN-kod: 2 / 4". Raqamlar hech
/// qachon matn sifatida chizilmaydi.
class PinDots extends StatefulWidget {
  const PinDots({super.key, required this.controller, this.cooldown});

  final PinEntryController controller;

  /// Kutish qolgan vaqti ("mm:ss"); null — nuqtalar.
  final String? cooldown;

  static const dotSize = 14.0;
  static const dotGap = 20.0;

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with TickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(vsync: this, duration: LockMotion.shake);
  late final AnimationController _wave = AnimationController(vsync: this, duration: LockMotion.wave);

  /// To'lqin to'xtagan joyidan nuqtalar 1 ga qaytishi (1 → 0).
  late final AnimationController _settle = AnimationController(vsync: this, duration: LockMotion.waveSettle);
  double _frozenWave = 0;
  Timer? _waveDelay;
  int _shakeSeq = 0;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _shakeSeq = widget.controller.shakeSeq;
    _verifying = widget.controller.verifying;
    widget.controller.addListener(_onEntry);
  }

  @override
  void didUpdateWidget(PinDots old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onEntry);
      widget.controller.addListener(_onEntry);
      _shakeSeq = widget.controller.shakeSeq;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onEntry);
    _waveDelay?.cancel();
    _shake.dispose();
    _wave.dispose();
    _settle.dispose();
    super.dispose();
  }

  void _onEntry() {
    final c = widget.controller;
    final reduce = lockReduceMotion(context);
    if (c.shakeSeq != _shakeSeq) {
      _shakeSeq = c.shakeSeq;
      if (!reduce) _shake.forward(from: 0);
    }
    if (c.verifying != _verifying) {
      _verifying = c.verifying;
      _waveDelay?.cancel();
      _waveDelay = null;
      if (_verifying && !reduce) {
        _waveDelay = Timer(LockMotion.waveDelay, () {
          _waveDelay = null;
          if (mounted && widget.controller.verifying) {
            _settle.value = 0;
            _wave.repeat();
          }
        });
      } else if (_wave.isAnimating) {
        // To'lqin yarmida uzilmaydi: joriy holatdan 120 ms da 1 ga qaytadi.
        _frozenWave = _wave.value;
        _wave
          ..stop()
          ..value = 0;
        if (reduce) {
          _settle.value = 0;
        } else {
          _settle.value = 1;
          unawaited(_settle.animateTo(0, curve: Curves.easeOutCubic).orCancel.catchError((_) {}));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = widget.controller;
    final cooldown = widget.cooldown;
    final cs = Theme.of(context).colorScheme;
    final dots = AnimatedBuilder(
      animation: Listenable.merge([c, _shake, _wave, _settle]),
      builder: (context, _) {
        final dx = _shake.isAnimating ? LockMotion.shakeOffset(_shake.value) : 0.0;
        final waving = _wave.isAnimating;
        final settle = waving ? 0.0 : _settle.value;
        double scaleOf(int i) {
          if (waving) return LockMotion.waveScale(_wave.value, i);
          if (settle > 0) return 1 - (1 - LockMotion.waveScale(_frozenWave, i)) * settle;
          return 1;
        }

        return Transform.translate(
          offset: Offset(dx, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < c.length; i++)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: i == 0 ? 0 : PinDots.dotGap),
                  child: Transform.scale(
                    scale: scaleOf(i),
                    child: _Dot(filled: i < c.count, error: c.error, color: cs.onPrimary),
                  ),
                ),
            ],
          ),
        );
      },
    );
    final timer = cooldown == null
        ? null
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              cooldown,
              textScaler: TextScaler.noScaling,
              style: (Theme.of(context).textTheme.displaySmall ?? const TextStyle()).copyWith(
                fontSize: 34,
                height: 40 / 34,
                fontWeight: FontWeight.w700,
                color: cs.onPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          );
    // Ekran o'quvchi yozuvi har raqamda yangilanadi.
    return ListenableBuilder(
      listenable: c,
      builder: (context, child) => Semantics(
        container: true,
        // Kutish taymeri har soniyada o'qilmasin (boshlanishi bir marta e'lon qilinadi).
        liveRegion: cooldown == null,
        label: cooldown == null ? l.securityLockDigitsA11y(c.count, c.length) : l.securityLockCooldownA11y(cooldown),
        child: child,
      ),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 40,
          child: AnimatedSwitcher(
            duration: lockDur(context, LockMotion.cooldown),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: timer == null
                ? KeyedSubtree(
                    key: const ValueKey('dots'),
                    child: Center(child: dots),
                  )
                : KeyedSubtree(
                    key: const ValueKey('timer'),
                    child: Center(child: timer),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Bitta nuqta: halqa yoki doira (kichrayib-kattalashib almashadi).
class _Dot extends StatelessWidget {
  const _Dot({required this.filled, required this.error, required this.color});

  final bool filled;
  final bool error;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduce = lockReduceMotion(context);
    final fill = error ? AppColors.panelAlert : color;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: filled ? 1 : 0),
      duration: reduce ? Duration.zero : (filled ? LockMotion.dotFill : LockMotion.reset),
      curve: filled ? Curves.easeOutBack : Curves.easeOutCubic,
      builder: (context, v, _) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: fill),
        duration: reduce ? Duration.zero : LockMotion.reset,
        builder: (context, c, _) => CustomPaint(
          size: const Size.square(PinDots.dotSize),
          painter: _DotPainter(v: v, fill: c ?? fill, ring: color.withValues(alpha: 0.75)),
        ),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({required this.v, required this.fill, required this.ring});

  /// 0 — halqa, 1 — doira (easeOutBack 1 dan ozgina oshadi).
  final double v;
  final Color fill;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final t = v.clamp(0.0, 1.0);
    if (t < 1) {
      // Halqa doira to'lishi bilan so'nadi (90 ms ichida — v ning birinchi yarmi).
      final ringAlpha = (1 - t * 2).clamp(0.0, 1.0);
      if (ringAlpha > 0) {
        canvas.drawCircle(
          c,
          r - 0.8,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = ring.withValues(alpha: ring.a * ringAlpha),
        );
      }
    }
    if (v > 0) {
      final scale = 0.55 + 0.45 * v;
      final alpha = (v * 2).clamp(0.0, 1.0);
      canvas.drawCircle(c, r * scale, Paint()..color = fill.withValues(alpha: fill.a * alpha));
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.v != v || old.fill != fill || old.ring != ring;
}
