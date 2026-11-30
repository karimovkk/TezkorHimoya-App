import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';

/// Hujjatning birinchi varag'i — haqiqiy, kichraytirilgan (shablon
/// sahifasidagi "stol" uchun). Ko'p varaqli hujjatda orqada keyingi
/// varaq(lar) cheti ko'rinadi (ko'pi bilan 2 ta, [step] pt siljib).
///
/// Bezak: ekran o'quvchiga berilmaydi (yonida "Hujjatni ko'rish" tugmasi
/// bo'ladi). Himoyalangan namunani chaqiruvchi `ProtectedContent` ichiga
/// qo'yadi. [DocSource.pages] manbani eskiz bo'shatmaydi (egasi chaqiruvchi);
/// [DocSource.load] natijasini — bo'shatadi.
class DocPageThumbnail extends StatefulWidget {
  const DocPageThumbnail({super.key, required this.source, this.width = 150, this.onPageCount});

  final DocSource source;

  /// Birinchi varaqning eni (pt).
  final double width;

  /// Varaqlar soni aniqlangach (va o'zgarganda) — masalan, "· 2 bet" uchun.
  final ValueChanged<int>? onPageCount;

  /// Orqadagi varaqlar siljishi.
  static const step = 6.0;
  static const maxBehind = 2;

  /// Eskizning to'liq o'lchami ([pageCount] varaqli hujjat uchun).
  static Size sizeFor(double width, int pageCount, {DocPageSpec spec = DocPageSpec.a4}) {
    final behind = (pageCount - 1).clamp(0, maxBehind);
    return Size(width + behind * step, width * spec.aspectRatio + behind * step);
  }

  @override
  State<DocPageThumbnail> createState() => _DocPageThumbnailState();
}

class _DocPageThumbnailState extends State<DocPageThumbnail> {
  DocLayout? _layout;
  ui.Image? _image;
  double _imageAspect = DocPageSpec.a4.aspectRatio;
  int _count = 0;
  int _token = 0;
  int _reported = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_token == 0) _start(widget.source);
  }

  @override
  void didUpdateWidget(DocPageThumbnail old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source || old.width != widget.width) _start(widget.source);
  }

  @override
  void dispose() {
    _token++;
    _layout?.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _start(DocSource source, {bool owned = false, int depth = 0}) {
    final token = ++_token;
    switch (source) {
      case final DocTextSource s:
        _layOut(s.parse(), DocPageSpec.a4, token);
      case DocBlocksSource(:final blocks, :final spec):
        _layOut(blocks, spec, token);
      case DocPagesSource(:final images):
        unawaited(_render(images, token, owned: owned));
      case DocLoadSource(:final loader):
        unawaited(_load(loader, token, depth));
    }
  }

  /// Oddiy hujjat — darhol; katta hujjat ([DocLayout.heavyChars]) — kadrlar
  /// orasida bo'lib-bo'lib (shu payt bo'sh oq varaq).
  void _layOut(List<DocBlock> blocks, DocPageSpec spec, int token) {
    if (DocLayout.charCount(blocks) <= DocLayout.heavyChars) {
      _setLayout(DocLayout.of(blocks, spec: spec));
      return;
    }
    unawaited(() async {
      final layout = await DocLayout.build(blocks, spec: spec, cancelled: () => !mounted || token != _token);
      if (layout == null) return;
      if (!mounted || token != _token) {
        layout.dispose();
        return;
      }
      setState(() => _setLayout(layout));
    }());
  }

  Future<void> _load(Future<DocSource> Function() loader, int token, int depth) async {
    try {
      final next = await loader();
      if (!mounted || token != _token) {
        if (next is DocPagesSource) next.images.dispose();
        return;
      }
      if (next is DocLoadSource && depth >= 3) return;
      setState(() => _start(next, owned: true, depth: depth + 1));
    } catch (_) {
      // Eskiz — bezak: xatoda bo'sh varaq qoladi (sahifaning o'z xato holati bor).
    }
  }

  Future<void> _render(DocPageImages images, int token, {required bool owned}) async {
    try {
      if (images.pageCount == 0) return;
      final size = images.pageSizePt(0);
      final px = widget.width * MediaQuery.devicePixelRatioOf(context);
      final image = await images.render(0, px);
      if (!mounted || token != _token) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
        _imageAspect = size.width <= 0 ? DocPageSpec.a4.aspectRatio : size.height / size.width;
        _count = images.pageCount;
      });
      _report();
    } catch (_) {
      // Bo'sh varaq qoladi.
    } finally {
      if (owned) images.dispose();
    }
  }

  void _setLayout(DocLayout layout) {
    final old = _layout;
    _layout = layout;
    _image?.dispose();
    _image = null;
    _count = layout.pageCount;
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _report();
  }

  void _report() {
    final cb = widget.onPageCount;
    if (cb == null || _count == _reported || _count == 0) return;
    _reported = _count;
    final count = _count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cb(count);
    });
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout;
    final spec = layout?.spec ?? DocPageSpec.a4;
    final aspect = _image != null ? _imageAspect : spec.aspectRatio;
    final behind = math.max(0, math.min(_count - 1, DocPageThumbnail.maxBehind));
    final w = widget.width;
    Widget sheet(int i, double shadow) {
      if (layout != null && i < layout.pages.length) {
        return DocSheet(page: layout.pages[i], spec: spec, width: w, shadow: shadow);
      }
      final image = i == 0 ? _image : null;
      return Container(
        width: w,
        height: w * aspect,
        decoration: BoxDecoration(
          color: DocPalette.paper,
          borderRadius: BorderRadius.circular(DocSheet.radius),
          boxShadow: DocPalette.sheetShadow(shadow),
        ),
        clipBehavior: Clip.antiAlias,
        child: image == null ? null : RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
      );
    }

    return ExcludeSemantics(
      child: SizedBox(
        width: w + behind * DocPageThumbnail.step,
        height: w * aspect + behind * DocPageThumbnail.step,
        child: Stack(
          children: [
            for (var i = behind; i >= 1; i--)
              Positioned(left: i * DocPageThumbnail.step, top: i * DocPageThumbnail.step, child: sheet(i, 0.6)),
            Positioned(left: 0, top: 0, child: sheet(0, 1)),
          ],
        ),
      ),
    );
  }
}
