import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Chat foni — Telegram'dagi naqshli "devor qog'ozi" (2026-11-26): yumshoq ko'kish gradient ustida xira huquqiy
/// belgilar (tarozi, qalqon, hujjat, bolg'a, qo'l siqish…) qiya to'rda. Bir marta chiziladi ([RepaintBoundary]),
/// harakat yo'q — kadr so'ramaydi. Qorong'i temada — to'q ko'k va yanada xira naqsh.
class ChatWallpaper extends StatelessWidget {
  const ChatWallpaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final top = dark ? Color.alphaBlend(cs.primary.withValues(alpha: 0.10), cs.surface) : const Color(0xFFDCE7F7);
    final bottom = dark ? Color.alphaBlend(cs.primary.withValues(alpha: 0.04), cs.surface) : const Color(0xFFEAF0F8);
    final ink = dark ? Colors.white.withValues(alpha: 0.035) : cs.primary.withValues(alpha: 0.07);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [top, bottom]),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _PatternPainter(ink))),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter(this.color);

  final Color color;

  static const _icons = [
    AppIcons.scales,
    AppIcons.shield,
    AppIcons.document,
    AppIcons.gavel,
    AppIcons.handshake,
    AppIcons.chat,
    AppIcons.lock,
    AppIcons.calendar,
    AppIcons.star,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const step = 64.0;
    final painters = [
      for (final icon in _icons)
        TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(fontFamily: icon.fontFamily, fontSize: 24, color: color),
          ),
        )..layout(),
    ];
    var n = 0;
    for (var row = 0; row * step < size.height + step; row++) {
      final shift = row.isOdd ? step / 2 : 0.0;
      for (var col = -1; col * step < size.width + step; col++) {
        final tp = painters[(n * 7 + row * 3) % painters.length];
        n++;
        final x = col * step + shift, y = row * step;
        canvas
          ..save()
          ..translate(x + 12, y + 12)
          ..rotate(((n % 5) - 2) * math.pi / 18)
          ..translate(-12, -12);
        tp.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => old.color != color;
}
