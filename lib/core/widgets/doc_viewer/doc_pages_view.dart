import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Varaq vidjeti uchun ma'lumot: [width] — ekrandagi eni, [near] — varaq
/// ko'rinib turibdi yoki yonida (PDF rasmi faqat shunda chiziladi), [zoom] —
/// kattalashtirish (1, 2 yoki 3 — rasm aniqligi uchun).
typedef DocPageSlot = ({int index, double width, bool near, int zoom});

/// "Varaq" rejimi: varaqlar kulrang "stol" ustida tik ketma-ket, ekran eniga
/// moslab (chetlarda 16 pt, planshetda ko'pi bilan 640). Barmoq bilan 1–4×
/// kattalashtiriladi; ikki marta bosilganda matn ustuni ekran eniga moslashadi
/// (≈1,3×, matn ≈ 11 pt) yoki asl o'lchamga qaytadi — bosilgan joy barmoq
/// ostida qoladi. "Harakatni kamaytirish"da — animatsiyasiz.
class DocPagesView extends StatefulWidget {
  const DocPagesView({
    super.key,
    required this.pageCount,
    required this.aspectOf,
    required this.pageBuilder,
    this.textInset,
    this.initialFraction = 0,
    this.bottomInset = 0,
    this.onPageChanged,
    this.onScroll,
  });

  final int pageCount;

  /// [index]-varaq balandligi / eni.
  final double Function(int index) aspectOf;
  final Widget Function(BuildContext context, DocPageSlot slot) pageBuilder;

  /// Varaq enining chap va o'ng hoshiya ulushi — ikki marta bosilganda matn
  /// ustuni ekranga moslanadi; null (PDF) — bosilgan joy atrofida 2×.
  final ({double left, double right})? textInset;

  /// Boshlang'ich surilish (0 — boshi, 1 — oxiri): rejim almashganda joy saqlanadi.
  final double initialFraction;

  /// Pastdagi qo'shimcha joy (suzuvchi tugmalar ostida varaq qolib ketmasin).
  final double bottomInset;

  /// Joriy varaq (0 dan) — ekranning yuqori uchdan birida turgan varaq.
  final ValueChanged<int>? onPageChanged;

  /// Har siljishda: surilish ulushi (0..1) va siljish (musbat — pastga surildi).
  final void Function(double fraction, double delta)? onScroll;

  static const _top = 16.0;
  static const _gap = 14.0;
  static const _bottom = 24.0;
  static const _maxScale = 4.0;

  /// Varaqning ekrandagi eni.
  static double sheetWidth(double viewport) => math.max(120.0, math.min(viewport - 32, 640.0));

  @override
  State<DocPagesView> createState() => _DocPagesViewState();
}

class _DocPagesViewState extends State<DocPagesView> with SingleTickerProviderStateMixin {
  TransformationController? _zoom;
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 280))
    ..addListener(_animate);
  Matrix4Tween? _tween;

  var _viewport = Size.zero;
  var _childHeight = 0.0;
  var _tops = <double>[];
  int _page = -1;
  var _near = (first: 0, last: 1);
  int _zoomBucket = 1;
  double _lastTy = 0;
  double _lastScale = 1;
  Offset? _tapAt;

  /// Oxirgi qurilgan varaq vidjetlari va ularning holati: holat (yaqinmi,
  /// aniqlik, eni) o'zgarmasa o'sha nusxa qaytadi (2026-11-21) — surishda
  /// yaqinlik o'zgarganda faqat chegaradagi 1–2 varaq qayta quriladi, uzun
  /// hujjatning hamma varag'i (va ekran o'quvchi matni) emas.
  final _built = <int, (DocPageSlot, Widget)>{};

  @override
  void didUpdateWidget(DocPagesView old) {
    super.didUpdateWidget(old);
    // Ota qayta qurildi: [DocPagesView.pageBuilder] yangi holatni olgan bo'lishi mumkin.
    _built.clear();
  }

  @override
  void dispose() {
    _anim.dispose();
    _zoom?.dispose();
    super.dispose();
  }

  TransformationController _controller(Size viewport) {
    final existing = _zoom;
    if (existing != null) return existing;
    // Boshlang'ich surilish birinchi qurilishdayoq (bir kadr ham boshida ko'rinmasin).
    final maxShift = math.max(0.0, _childHeight - viewport.height);
    final ty = -(widget.initialFraction.clamp(0.0, 1.0) * maxShift);
    _lastTy = ty;
    final m = Matrix4.translationValues(0, ty, 0);
    final v = _visible(m);
    _near = (first: v.first, last: v.last);
    final c = TransformationController(m)..addListener(_onTransform);
    _zoom = c;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onTransform();
    });
    return c;
  }

  /// [m] holatida ko'rinib turgan varaqlar oralig'i (yonidagilar bilan) va joriy varaq.
  ({int first, int last, int page}) _visible(Matrix4 m) {
    final s = m.getMaxScaleOnAxis();
    final ty = m.getTranslation().y;
    final h = _viewport.height;
    final sheet = DocPagesView.sheetWidth(_viewport.width);
    // Joriy varaq: ekranning yuqori uchdan biridagi chiziq qaysi varaqda.
    final line = (-ty + h * 0.3) / s;
    final top = -ty / s - h;
    final bottom = (-ty + h) / s + h;
    var page = 0;
    var first = _tops.length;
    var last = -1;
    for (var i = 0; i < _tops.length; i++) {
      if (_tops[i] <= line) page = i;
      final pageBottom = _tops[i] + sheet * widget.aspectOf(i);
      if (pageBottom >= top && _tops[i] <= bottom) {
        first = math.min(first, i);
        last = math.max(last, i);
      }
    }
    return (first: first, last: last, page: page);
  }

  void _geometry(double width) {
    final sheet = DocPagesView.sheetWidth(width);
    final tops = <double>[];
    var y = DocPagesView._top;
    for (var i = 0; i < widget.pageCount; i++) {
      if (i > 0) y += DocPagesView._gap;
      tops.add(y);
      y += sheet * widget.aspectOf(i);
    }
    _tops = tops;
    _childHeight = y + DocPagesView._bottom + widget.bottomInset;
  }

  void _onTransform() {
    final zoom = _zoom;
    if (zoom == null || !mounted) return;
    final m = zoom.value;
    final s = m.getMaxScaleOnAxis();
    final ty = m.getTranslation().y;
    final v = _visible(m);
    if (v.page != _page) {
      _page = v.page;
      widget.onPageChanged?.call(v.page);
    }
    // Ko'rinib turgan va yonidagi varaqlar (PDF rasmlari shular uchun) va rasm aniqligi.
    final bucket = s < 1.5 ? 1 : (s < 2.5 ? 2 : 3);
    if ((v.first, v.last) != (_near.first, _near.last) || bucket != _zoomBucket) {
      setState(() {
        _near = (first: v.first, last: v.last);
        _zoomBucket = bucket;
      });
    }
    final maxShift = math.max(1.0, math.max(_childHeight, _viewport.height) * s - _viewport.height);
    // Kattalashtirish surish emas: masshtab o'zgargan kadrda siljish berilmaydi.
    final zooming = (s - _lastScale).abs() > 0.001;
    widget.onScroll?.call((-ty / maxShift).clamp(0.0, 1.0), zooming ? 0 : _lastTy - ty);
    _lastTy = ty;
    _lastScale = s;
  }

  /// [m] ni ruxsat etilgan chegaraga keltiradi (varaqlar ekrandan chiqib ketmasin).
  Matrix4 _clamp(double s, double tx, double ty) {
    final w = _viewport.width;
    final h = _viewport.height;
    final x = tx.clamp(math.min(0.0, w - w * s), 0.0).toDouble();
    final y = ty.clamp(math.min(0.0, h - math.max(_childHeight, h) * s), 0.0).toDouble();
    return Matrix4.diagonal3Values(s, s, 1)..setTranslationRaw(x, y, 0);
  }

  void _toggleZoom(Offset tap) {
    final zoom = _zoom;
    if (zoom == null) return;
    final m = zoom.value;
    final s = m.getMaxScaleOnAxis();
    final w = _viewport.width;
    final child = MatrixUtils.transformPoint(Matrix4.inverted(m), tap);
    double target;
    double tx;
    if (s > 1.05) {
      target = 1;
      tx = 0;
    } else {
      final inset = widget.textInset;
      if (inset != null) {
        // Matn ustuni (hoshiyasiz) ekran eniga — chetlarda 10 pt.
        final sheet = DocPagesView.sheetWidth(w);
        final side = (w - sheet) / 2;
        final text = sheet * (1 - inset.left - inset.right);
        target = (w / (text + 20)).clamp(1.25, DocPagesView._maxScale);
        tx = -(side + sheet * inset.left - 10) * target;
      } else {
        target = 2;
        tx = tap.dx - child.dx * target;
      }
    }
    final to = _clamp(target, tx, tap.dy - child.dy * target);
    if (reduceMotionOf(context)) {
      zoom.value = to;
      return;
    }
    _tween = Matrix4Tween(begin: m, end: to);
    _anim.forward(from: 0);
  }

  void _animate() {
    final t = _tween;
    final zoom = _zoom;
    if (t == null || zoom == null) return;
    zoom.value = t.transform(Curves.easeOutCubic.transform(_anim.value));
  }

  /// [slot] dagi varaq: oldingi qurilgan holati bilan bir xil bo'lsa — o'sha nusxa.
  Widget _sheet(BuildContext context, DocPageSlot slot) {
    final last = _built[slot.index];
    if (last != null && last.$1 == slot) return last.$2;
    final page = widget.pageBuilder(context, slot);
    _built[slot.index] = (slot, page);
    return page;
  }

  @override
  Widget build(BuildContext context) {
    if (_built.length > widget.pageCount) _built.removeWhere((i, _) => i >= widget.pageCount);
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        final resized = size != _viewport;
        _viewport = size;
        _geometry(size.width);
        final zoom = _controller(size);
        if (resized) {
          // Burilish yoki panel o'zgarishi: joriy holat yangi chegaraga keltiriladi.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final m = zoom.value;
            final t = m.getTranslation();
            final fixed = _clamp(m.getMaxScaleOnAxis(), t.x, t.y);
            if (fixed != m) zoom.value = fixed;
          });
        }
        final sheet = DocPagesView.sheetWidth(size.width);
        final side = (size.width - sheet) / 2;
        return GestureDetector(
          onDoubleTapDown: (d) => _tapAt = d.localPosition,
          onDoubleTap: () => _toggleZoom(_tapAt ?? Offset(size.width / 2, size.height / 3)),
          child: InteractiveViewer(
            transformationController: zoom,
            constrained: false,
            minScale: 1,
            maxScale: DocPagesView._maxScale,
            onInteractionStart: (_) => _anim.stop(),
            child: SizedBox(
              width: size.width,
              height: math.max(_childHeight, size.height),
              child: Stack(
                children: [
                  for (var i = 0; i < widget.pageCount; i++)
                    Positioned(
                      left: side,
                      top: _tops[i],
                      child: _sheet(context, (
                        index: i,
                        width: sheet,
                        near: i >= _near.first - 1 && i <= _near.last + 1,
                        zoom: _zoomBucket,
                      )),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
