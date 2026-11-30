import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/physics.dart' show SpringDescription, SpringSimulation;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_image.dart';

/// Rasm (normallashgan, 0…1) ↔ ekran: rasm [rect] ga [turns] chorak burilib joylashgan.
class ScanCropMapping {
  const ScanCropMapping(this.rect, this.turns);

  final Rect rect;
  final int turns;

  Offset toView(Offset p) {
    final r = rect;
    return switch (turns % 4) {
      1 => Offset(r.left + (1 - p.dy) * r.width, r.top + p.dx * r.height),
      2 => Offset(r.left + (1 - p.dx) * r.width, r.top + (1 - p.dy) * r.height),
      3 => Offset(r.left + p.dy * r.width, r.top + (1 - p.dx) * r.height),
      _ => Offset(r.left + p.dx * r.width, r.top + p.dy * r.height),
    };
  }

  Offset toImage(Offset q) {
    final r = rect;
    final x = r.width <= 0 ? 0.0 : (q.dx - r.left) / r.width;
    final y = r.height <= 0 ? 0.0 : (q.dy - r.top) / r.height;
    return switch (turns % 4) {
      1 => Offset(y, 1 - x),
      2 => Offset(1 - x, 1 - y),
      3 => Offset(1 - y, x),
      _ => Offset(x, y),
    };
  }

  /// [image] o'lchamli rasm [area] ichida (burilgani bilan) qayerda turadi.
  static Rect fit(Rect area, Size image, int turns) {
    final iw = image.width > 0 ? image.width : 210.0;
    final ih = image.height > 0 ? image.height : 297.0;
    final odd = turns.isOdd;
    final dw = odd ? ih : iw;
    final dh = odd ? iw : ih;
    final s = math.min(area.width / dw, area.height / dh);
    return Rect.fromCenter(center: area.center, width: dw * s, height: dh * s);
  }
}

/// Kesish maydoni (CamScanner'dagidek, 2026-11-24): rasm ustida to'rtburchak —
/// 4 burchak va 4 tomon tutqichi (bosiladigan joy 48 pt), to'rtburchakdan
/// tashqarisi xiralashgan. Tutqich ushlanganda u prujinadek kattalashadi va
/// tepada lupa chiqadi (burchak atrofi 2,4× kattalashgan, o'rtasida "+").
/// Noto'g'ri shakl (qavariq emas, juda kichik) — chiziqlar qizil.
class ScanCropView extends StatefulWidget {
  const ScanCropView({
    super.key,
    required this.image,
    required this.quad,
    required this.turns,
    required this.valid,
    required this.onChanged,
  });

  /// Kesish asosi (galereya suratining asli yoki skan).
  final DocScanPage image;
  final ScanQuad quad;
  final int turns;
  final bool valid;
  final ValueChanged<ScanQuad> onChanged;

  /// Rasm atrofidagi joy (tutqichlar chetga sig'sin).
  static const pad = 28.0;

  @override
  State<ScanCropView> createState() => _ScanCropViewState();
}

class _ScanCropViewState extends State<ScanCropView> with SingleTickerProviderStateMixin {
  late final AnimationController _grab = AnimationController.unbounded(vsync: this);
  static const _springy = SpringDescription(mass: 1, stiffness: 520, damping: 20);

  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _image;

  ScanCropMapping _map = const ScanCropMapping(Rect.zero, 0);
  int? _active;
  Offset _startTouch = Offset.zero;
  List<Offset> _startView = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(ScanCropView old) {
    super.didUpdateWidget(old);
    if (old.image.path != widget.image.path) _resolve();
  }

  void _resolve() {
    final page = widget.image;
    final own = math.max(page.width, page.height);
    final side = own > 0 ? math.min(own, 2048) : 2048;
    final stream = ScanPageImage.providerOf(page, side).resolve(createLocalImageConfiguration(context));
    if (_stream?.key != null && stream.key == _stream?.key) return;
    _stop();
    _stream = stream;
    final listener = ImageStreamListener((info, _) {
      final image = info.image.clone();
      info.dispose();
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
      });
    }, onError: (_, _) {});
    _listener = listener;
    stream.addListener(listener);
  }

  void _stop() {
    final l = _listener;
    if (l != null) _stream?.removeListener(l);
    _listener = null;
    _stream = null;
  }

  @override
  void dispose() {
    _stop();
    _grab.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _bounce(double target) {
    if (reduceMotionOf(context)) {
      _grab.value = target;
      return;
    }
    unawaited(_grab.animateWith(SpringSimulation(_springy, _grab.value, target, _grab.velocity)));
  }

  List<Offset> get _view => [for (final p in widget.quad.points) _map.toView(p)];

  /// Ushlangan joy: 0…3 — burchaklar, 4…7 — tomonlar (yuqori, o'ng, past, chap).
  int? _hit(Offset at) {
    final v = _view;
    int? best;
    var bestD = 34.0;
    for (var i = 0; i < 4; i++) {
      final d = (v[i] - at).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    for (var e = 0; e < 4; e++) {
      final mid = (v[e] + v[(e + 1) % 4]) / 2;
      // Burchak teng masofada bo'lsa — burchak ustun.
      final d = (mid - at).distance + 6;
      if (d < bestD) {
        bestD = d;
        best = 4 + e;
      }
    }
    return best;
  }

  void _onStart(DragStartDetails d) {
    final hit = _hit(d.localPosition);
    if (hit == null) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _active = hit;
      _startTouch = d.localPosition;
      _startView = _view;
    });
    _bounce(1);
  }

  void _onUpdate(DragUpdateDetails d) {
    final a = _active;
    if (a == null) return;
    final r = _map.rect;
    var delta = d.localPosition - _startTouch;
    final pts = [...widget.quad.points];
    if (a < 4) {
      final p = _startView[a] + delta;
      final clamped = Offset(p.dx.clamp(r.left, r.right), p.dy.clamp(r.top, r.bottom));
      pts[a] = _map.toImage(clamped);
    } else {
      final i = a - 4, j = (a - 3) % 4;
      final p = _startView[i], q = _startView[j];
      // Ikkala burchak ham rasm ichida qolsin.
      final dx = delta.dx.clamp(r.left - math.min(p.dx, q.dx), r.right - math.max(p.dx, q.dx));
      final dy = delta.dy.clamp(r.top - math.min(p.dy, q.dy), r.bottom - math.max(p.dy, q.dy));
      delta = Offset(dx, dy);
      pts[i] = _map.toImage(p + delta);
      pts[j] = _map.toImage(q + delta);
    }
    widget.onChanged(ScanQuad.of(pts).clamped());
  }

  void _onEnd() {
    if (_active == null) return;
    setState(() => _active = null);
    _bounce(0);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        const pad = ScanCropView.pad;
        final area = Rect.fromLTWH(pad, pad, math.max(1, c.maxWidth - pad * 2), math.max(1, c.maxHeight - pad * 2));
        final page = widget.image;
        _map = ScanCropMapping(
          ScanCropMapping.fit(area, Size(page.width.toDouble(), page.height.toDouble()), widget.turns),
          widget.turns,
        );
        return Semantics(
          label: l.scannerCropArea,
          hint: l.scannerCropHint,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onPanStart: _onStart,
            onPanUpdate: _onUpdate,
            onPanEnd: (_) => _onEnd(),
            onPanCancel: _onEnd,
            child: AnimatedBuilder(
              animation: _grab,
              builder: (context, _) => CustomPaint(
                size: Size(c.maxWidth, c.maxHeight),
                painter: _CropPainter(
                  image: _image,
                  map: _map,
                  quad: widget.quad,
                  valid: widget.valid,
                  active: _active,
                  grab: _grab.value,
                  line: widget.valid ? cs.primary : cs.error,
                  scrim: DocPalette.ink.withValues(alpha: 0.42),
                  paper: DocPalette.paper,
                  desk: DocPalette.desk(cs),
                  shadow: cs.shadow,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CropPainter extends CustomPainter {
  _CropPainter({
    required this.image,
    required this.map,
    required this.quad,
    required this.valid,
    required this.active,
    required this.grab,
    required this.line,
    required this.scrim,
    required this.paper,
    required this.desk,
    required this.shadow,
  });

  final ui.Image? image;
  final ScanCropMapping map;
  final ScanQuad quad;
  final bool valid;
  final int? active;
  final double grab;
  final Color line;
  final Color scrim;
  final Color paper;
  final Color desk;
  final Color shadow;

  static const _corner = 11.0;
  static const _loupe = 58.0;
  static const _zoom = 2.4;

  void _drawImage(Canvas canvas) {
    final r = map.rect;
    final img = image;
    if (img == null) {
      canvas.drawRect(r, Paint()..color = paper);
      return;
    }
    final odd = map.turns.isOdd;
    final w = odd ? r.height : r.width;
    final h = odd ? r.width : r.height;
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(map.turns * math.pi / 2)
      ..drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = map.rect;
    final pts = [for (final p in quad.points) map.toView(p)];
    final poly = Path()..addPolygon(pts, true);

    canvas.drawRect(r.shift(const Offset(0, 3)), Paint()..color = shadow.withValues(alpha: 0.10));
    _drawImage(canvas);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(r)
      ..addPath(poly, Offset.zero);
    canvas.drawPath(outside, Paint()..color = scrim);

    final halo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeJoin = StrokeJoin.round
      ..color = paper.withValues(alpha: 0.75);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = line;
    canvas
      ..drawPath(poly, halo)
      ..drawPath(poly, edge);

    final fill = Paint()..color = paper;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = line;
    final soft = Paint()
      ..color = shadow.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    // Tomon tutqichlari: tomon yo'nalishidagi kapsula.
    for (var e = 0; e < 4; e++) {
      final a = pts[e], b = pts[(e + 1) % 4];
      final mid = (a + b) / 2;
      final k = active == 4 + e ? 1 + 0.3 * grab : 1.0;
      canvas
        ..save()
        ..translate(mid.dx, mid.dy)
        ..rotate(math.atan2(b.dy - a.dy, b.dx - a.dx))
        ..scale(k);
      final cap = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 26, height: 8),
        const Radius.circular(4),
      );
      canvas
        ..drawRRect(cap.shift(const Offset(0, 1)), soft)
        ..drawRRect(cap, fill)
        ..drawRRect(cap, ring..strokeWidth = 2)
        ..restore();
    }
    // Burchaklar: oq doira, chegarasi ko'k (noto'g'ri bo'lsa — qizil).
    for (var i = 0; i < 4; i++) {
      final k = active == i ? 1 + 0.35 * grab : 1.0;
      final rad = _corner * k;
      canvas
        ..drawCircle(pts[i] + const Offset(0, 1), rad, soft)
        ..drawCircle(pts[i], rad, fill)
        ..drawCircle(pts[i], rad, ring..strokeWidth = 2.5);
    }

    final a = active;
    if (a != null && image != null) {
      final focus = a < 4 ? pts[a] : (pts[a - 4] + pts[(a - 3) % 4]) / 2;
      _drawLoupe(canvas, size, focus, poly);
    }
  }

  void _drawLoupe(Canvas canvas, Size size, Offset focus, Path poly) {
    const m = _loupe + 10;
    // Barmoq ostida qolmasin: lupa chap tepada, barmoq u yerda bo'lsa — o'ng tepada.
    var center = const Offset(m, m);
    if ((focus - center).distance < _loupe * 2.6) center = Offset(size.width - m, m);
    final circle = Rect.fromCircle(center: center, radius: _loupe);
    canvas
      ..drawCircle(
        center + const Offset(0, 3),
        _loupe + 1,
        Paint()
          ..color = shadow.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..save()
      ..clipPath(Path()..addOval(circle))
      ..drawRect(circle, Paint()..color = desk)
      ..translate(center.dx, center.dy)
      ..scale(_zoom)
      ..translate(-focus.dx, -focus.dy);
    _drawImage(canvas);
    canvas
      ..drawPath(
        poly,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 / _zoom
          ..color = line,
      )
      ..restore();
    final cross = Paint()
      ..color = line
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(center - const Offset(9, 0), center + const Offset(9, 0), cross)
      ..drawLine(center - const Offset(0, 9), center + const Offset(0, 9), cross)
      ..drawCircle(
        center,
        _loupe,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = paper,
      );
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.image != image ||
      old.map.rect != map.rect ||
      old.map.turns != map.turns ||
      old.quad != quad ||
      old.valid != valid ||
      old.active != active ||
      old.grab != grab ||
      old.line != line;
}
