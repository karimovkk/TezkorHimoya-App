import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ovoz to'lqini: yumaloq ustunchalar. [progress] gacha — [active] rangda,
/// qolgani — [inactive]. [live] — yozilayotgan ovoz: eng yangi o'lchov o'ngda,
/// eskilari chapga suriladi va xiralashadi (web `VoiceBar`).
class VoiceWaveform extends StatelessWidget {
  const VoiceWaveform({
    super.key,
    required this.levels,
    required this.active,
    required this.inactive,
    this.progress = 0,
    this.live = false,
    this.height = 28,
  });

  final List<double> levels;
  final Color active;
  final Color inactive;
  final double progress;
  final bool live;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(
      painter: _WavePainter(levels: levels, active: active, inactive: inactive, progress: progress, live: live),
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.levels,
    required this.active,
    required this.inactive,
    required this.progress,
    required this.live,
  });

  final List<double> levels;
  final Color active;
  final Color inactive;
  final double progress;
  final bool live;

  static const _bar = 3.0;
  static const _gap = 2.0;
  static const _min = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final count = math.max(1, ((size.width + _gap) / (_bar + _gap)).floor());
    final paint = Paint()..style = PaintingStyle.fill;
    final radius = const Radius.circular(_bar / 2);
    if (live) {
      // Eng yangi o'lchov o'ng chetda; bo'sh joy — nuqtalar (sokinlik).
      final shown = levels.length > count ? levels.sublist(levels.length - count) : levels;
      for (var i = 0; i < count; i++) {
        final x = size.width - (count - i) * (_bar + _gap) + _gap;
        final k = i - (count - shown.length);
        final v = k >= 0 ? shown[k] : 0.0;
        final h = math.max(_min, v.clamp(0, 1) * size.height);
        final t = count <= 1 ? 1.0 : i / (count - 1);
        paint.color = Color.lerp(inactive, active, k >= 0 ? 0.35 + 0.65 * t : 0)!;
        canvas.drawRRect(RRect.fromLTRBR(x, (size.height - h) / 2, x + _bar, (size.height + h) / 2, radius), paint);
      }
      return;
    }
    final values = _resample(levels, count);
    final total = count * (_bar + _gap) - _gap;
    final start = math.max(0.0, (size.width - total) / 2);
    final split = progress.clamp(0, 1) * count;
    for (var i = 0; i < count; i++) {
      final x = start + i * (_bar + _gap);
      final h = math.max(_min, values[i].clamp(0, 1) * size.height);
      paint.color = i < split ? active : inactive;
      canvas.drawRRect(RRect.fromLTRBR(x, (size.height - h) / 2, x + _bar, (size.height + h) / 2, radius), paint);
    }
  }

  /// [src] ni [n] ta ustunga (yetmasa — chiziqli oraliq bilan) keltiradi.
  static List<double> _resample(List<double> src, int n) {
    if (src.isEmpty) return List.filled(n, 0.2);
    if (src.length == n) return src;
    return [for (var i = 0; i < n; i++) src[math.min(src.length - 1, (i * src.length / n).floor())]];
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress ||
      old.live != live ||
      old.active != active ||
      old.inactive != inactive ||
      !identical(old.levels, levels);
}
