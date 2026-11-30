import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';

/// "Fayllarim" belgisi — iPhone "Fayllar" ilovasidagidek (2026-11-26, egasi: "folderlarni alohida iPhone'nikidek
/// qilish kerak, oddiy fayllarning ustidan qanaqa fayl ekanligi ko'rinib turishi kerak"):
/// - papka — yumshoq ko'k papka (orqa qavat, tilcha, old qavat gradient bilan); [badge] — old qavatda oq belgi
///   (mijoz papkasi — odam, «Mijozlar» — guruh);
/// - fayl — buklangan burchakli oq varaq, pastida turi rangli yorliqda ("PDF", "DOCX", "XLSX" …), varaq o'rtasida
///   turining kichik belgisi (rasm, ovoz, video) yoki matn chiziqlari (hujjat).
class WsGlyph extends StatelessWidget {
  const WsGlyph.folder({super.key, this.badge, this.size = 44}) : file = null;

  const WsGlyph.file(WorkspaceFile this.file, {super.key, this.size = 44}) : badge = null;

  final WorkspaceFile? file;
  final IconData? badge;
  final double size;

  /// Fayl turi rangi (yorliq va belgi).
  static Color tint(WorkspaceFileKind kind) => switch (kind) {
    WorkspaceFileKind.pdf => const Color(0xFFE5484D),
    WorkspaceFileKind.word => const Color(0xFF2B6CF0),
    WorkspaceFileKind.sheet => const Color(0xFF1E9E5A),
    WorkspaceFileKind.image => const Color(0xFF8E4EC6),
    WorkspaceFileKind.audio => const Color(0xFFE5468F),
    WorkspaceFileKind.video => const Color(0xFFF2711C),
    WorkspaceFileKind.other => const Color(0xFF6E7781),
  };

  @override
  Widget build(BuildContext context) {
    final f = file;
    if (f == null) return _folder(context);
    return _file(context, f);
  }

  Widget _folder(BuildContext context) {
    final b = badge;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _FolderPainter(dark: Theme.of(context).brightness == Brightness.dark),
        child: b == null
            ? null
            : Padding(
                padding: EdgeInsets.only(top: size * 0.3),
                child: Center(
                  child: Icon(b, size: size * 0.36, color: Colors.white.withValues(alpha: 0.95)),
                ),
              ),
      ),
    );
  }

  Widget _file(BuildContext context, WorkspaceFile f) {
    final kind = f.kind;
    final color = tint(kind);
    final label = (f.typeLabel.isEmpty ? '?' : f.typeLabel);
    final IconData? mark = switch (kind) {
      WorkspaceFileKind.image => AppIcons.gallery,
      WorkspaceFileKind.audio => AppIcons.waveform,
      WorkspaceFileKind.video => AppIcons.video,
      _ => null,
    };
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PagePainter(dark: dark, lines: mark == null, lineColor: color),
        child: Stack(
          children: [
            if (mark != null)
              Positioned(
                left: 0,
                right: 0,
                top: size * 0.16,
                child: Icon(mark, size: size * 0.34, color: color),
              ),
            Positioned(
              left: size * 0.08,
              right: size * 0.08,
              bottom: size * 0.06,
              child: Container(
                height: size * 0.3,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.07)),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      label.length > 4 ? label.substring(0, 4) : label,
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: size * 0.2,
                        height: 1,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderPainter extends CustomPainter {
  _FolderPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final top = h * 0.14, body = h * 0.86;
    final r = Radius.circular(w * 0.1);
    // Orqa qavat va tilcha.
    final back = Path()
      ..moveTo(0, top + w * 0.1)
      ..quadraticBezierTo(0, top, w * 0.1, top)
      ..lineTo(w * 0.36, top)
      ..quadraticBezierTo(w * 0.42, top, w * 0.46, top + h * 0.08)
      ..lineTo(w * 0.9, top + h * 0.08)
      ..quadraticBezierTo(w, top + h * 0.08, w, top + h * 0.18)
      ..lineTo(w, body)
      ..lineTo(0, body)
      ..close();
    canvas.drawPath(back, Paint()..color = dark ? const Color(0xFF3B6FD8) : const Color(0xFF5A9BF6));
    // Old qavat (gradient, yumshoq soya).
    final front = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, top + h * 0.2, w, body - top - h * 0.2),
      topLeft: r,
      topRight: r,
      bottomLeft: r,
      bottomRight: r,
    );
    canvas.drawRRect(
      front.shift(const Offset(0, 1)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawRRect(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? const [Color(0xFF6EA4FF), Color(0xFF3D7BF0)] : const [Color(0xFF8FC1FF), Color(0xFF5B9DF8)],
        ).createShader(front.outerRect),
    );
    // Old qavat ustidagi ingichka yorug' chiziq.
    canvas.drawLine(
      Offset(w * 0.06, top + h * 0.23),
      Offset(w * 0.94, top + h * 0.23),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = math.max(1, w * 0.02),
    );
  }

  @override
  bool shouldRepaint(_FolderPainter old) => old.dark != dark;
}

class _PagePainter extends CustomPainter {
  _PagePainter({required this.dark, required this.lines, required this.lineColor});

  final bool dark;
  final bool lines;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final left = w * 0.14, right = w * 0.86, top = 0.0, bottom = h;
    final fold = w * 0.22;
    final page = Path()
      ..moveTo(left + w * 0.06, top)
      ..lineTo(right - fold, top)
      ..lineTo(right, top + fold)
      ..lineTo(right, bottom - w * 0.06)
      ..quadraticBezierTo(right, bottom, right - w * 0.06, bottom)
      ..lineTo(left + w * 0.06, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - w * 0.06)
      ..lineTo(left, top + w * 0.06)
      ..quadraticBezierTo(left, top, left + w * 0.06, top)
      ..close();
    canvas.drawPath(
      page.shift(const Offset(0, 1)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.4 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
    canvas.drawPath(page, Paint()..color = dark ? const Color(0xFF2C2E33) : Colors.white);
    canvas.drawPath(
      page,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = dark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFDCE1E8),
    );
    // Buklangan burchak.
    final corner = Path()
      ..moveTo(right - fold, top)
      ..lineTo(right - fold, top + fold - w * 0.04)
      ..quadraticBezierTo(right - fold, top + fold, right - fold + w * 0.04, top + fold)
      ..lineTo(right, top + fold)
      ..close();
    canvas.drawPath(corner, Paint()..color = dark ? const Color(0xFF41444B) : const Color(0xFFE6EAF0));
    if (lines) {
      final p = Paint()
        ..color = lineColor.withValues(alpha: 0.28)
        ..strokeWidth = math.max(1.2, h * 0.035)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final y = h * (0.24 + i * 0.12);
        final end = i == 0 ? right - fold - w * 0.04 : right - w * (i == 2 ? 0.22 : 0.1);
        canvas.drawLine(Offset(left + w * 0.1, y), Offset(end, y), p);
      }
    }
  }

  @override
  bool shouldRepaint(_PagePainter old) => old.dark != dark || old.lines != lines || old.lineColor != lineColor;
}
