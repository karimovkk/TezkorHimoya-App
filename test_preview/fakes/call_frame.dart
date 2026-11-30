// Qo'ng'iroq ko'rinishlari uchun telefon ramkasi (status bar, Dynamic Island
// yoki "qosh", uy chizig'i, xavfsiz hudud) — `call_screens_preview_test.dart`
// va `call_recording_preview_test.dart` uchun umumiy. Faqat rasm ramkasi.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

/// Ko'rinish qurilmasi: o'lcham va xavfsiz hudud.
class CallPreviewDevice {
  const CallPreviewDevice(this.tag, this.size, this.top, this.bottom, this.island);

  /// iPhone 15/16/17 Pro — Dynamic Island.
  static const pro = CallPreviewDevice('393', Size(393, 852), 59, 34, true);

  /// iPhone 12/13 mini, 11 Pro — "qosh".
  static const mini = CallPreviewDevice('375', Size(375, 812), 44, 34, false);

  final String tag;
  final Size size;
  final double top;
  final double bottom;
  final bool island;
}

/// Telefon ramkasi: xavfsiz hudud, status bar, orol/qosh, uy chizig'i.
class CallPreviewFrame extends StatelessWidget {
  const CallPreviewFrame({
    super.key,
    required this.device,
    required this.child,
    this.light = false,
    this.time = '14:05',
  });

  final CallPreviewDevice device;
  final Widget child;
  final bool light;
  final String time;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final insets = EdgeInsets.only(top: device.top, bottom: device.bottom);
    final ink = light ? AppColors.brandInk : const Color(0xFFFFFFFF);
    return MediaQuery(
      // Halqalar — harakatsiz kadr (rasm har safar bir xil).
      data: mq.copyWith(padding: insets, viewPadding: insets, viewInsets: EdgeInsets.zero, disableAnimations: true),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: device.top,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StatusBar(color: ink, time: time, notch: !device.island),
              ),
            ),
          ),
          if (device.island)
            Positioned(
              top: 11,
              left: (device.size.width - 124) / 2,
              width: 124,
              height: 36,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF000000),
                  borderRadius: BorderRadius.all(Radius.circular(99)),
                ),
              ),
            )
          else
            Positioned(
              top: 0,
              left: (device.size.width - 204) / 2,
              width: 204,
              height: 30,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF000000),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
              ),
            ),
          Positioned(
            bottom: 8,
            left: (device.size.width - 136) / 2,
            width: 136,
            height: 5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: light ? 0.9 : 0.85),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends CustomPainter {
  const _StatusBar({required this.color, required this.time, required this.notch});

  final Color color;
  final String time;
  final bool notch;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = notch ? size.height * 0.5 - 1 : size.height * 0.5 + 1;
    final label = TextPainter(
      text: TextSpan(
        text: time,
        style: TextStyle(
          fontFamily: AppText.body,
          fontSize: notch ? 15.5 : 17,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final center = notch ? 50.0 : size.width * 0.125 + 27;
    label.paint(canvas, Offset(center - label.width / 2, cy - label.height / 2));
    label.dispose();
    final fill = Paint()..color = color;
    final k = notch ? 0.86 : 1.0;
    var x = size.width - (notch ? 80 : 108);
    for (var i = 0; i < 4; i++) {
      final h = (4 + i * 2.6) * k;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + i * 4.6 * k, cy + 5 * k - h, 3 * k, h), const Radius.circular(1)),
        fill,
      );
    }
    x += 23 * k;
    final wifi = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * k
      ..strokeCap = StrokeCap.round;
    final c = Offset(x + 8 * k, cy + 5 * k);
    for (final r in const [3.5, 7.5, 11.5]) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * k), -math.pi * 0.78, math.pi * 0.56, false, wifi);
    }
    canvas.drawCircle(c, 1.4 * k, fill);
    x += 23 * k;
    final faint = color.withValues(alpha: 0.4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, cy - 6 * k, 25 * k, 12 * k), Radius.circular(3.5 * k)),
      Paint()
        ..color = faint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + 2 * k, cy - 4 * k, 17 * k, 8 * k), Radius.circular(2 * k)),
      fill,
    );
  }

  @override
  bool shouldRepaint(_StatusBar old) => old.color != color || old.time != time || old.notch != notch;
}
