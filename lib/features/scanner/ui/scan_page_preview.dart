import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_live_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_crop_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_review_screen.dart' show removeScanPage;
import 'package:tezkor_himoya_app/features/scanner/ui/edit/scan_edit_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_text_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_filter_strip.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_image.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_preview_bar.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_tool_glyph.dart';

/// Sahifa ochilganda qaysi asbob ochiq turadi.
enum ScanPageTool { none, filter }

/// Sahifa to'liq ekranda — tahrirlash (CamScanner'dagidek, 2026-11-24):
/// kulrang "stol"da sahifa, chimchilab kattalashtirish (1–5×, ikki marta
/// bosish — 2,5×), yonga surib keyingi sahifa; sarlavhada "2 / 5". Pastda
/// asboblar: «Kesish» (burchaklar va perspektiva), «Filtr» (5 ta jonli
/// eskiz, «Hammasiga»), «Burish», iPhone'da «Matn» (sahifa matni) va
/// «O'chirish» ("Qaytarish" bilan). Filtr tanlansa sahifa darhol yangi
/// ko'rinishda (o'rta o'lchamda), to'liq natija fonda tayyorlanadi.
/// Oxirgi sahifa o'chirilsa — yopiladi.
class ScanPagePreview extends ConsumerStatefulWidget {
  const ScanPagePreview({super.key, required this.initialKey, this.tool = ScanPageTool.none});

  final int initialKey;
  final ScanPageTool tool;

  /// Ildiz navigatorida ochadi.
  static Future<void> open(BuildContext context, int key, {ScanPageTool tool = ScanPageTool.none}) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => ScanPagePreview(initialKey: key, tool: tool),
        ),
      );

  @override
  ConsumerState<ScanPagePreview> createState() => _ScanPagePreviewState();
}

class _ScanPagePreviewState extends ConsumerState<ScanPagePreview> {
  late int _key = widget.initialKey;
  late final PageController _pager = PageController(
    initialPage: ref.read(scanReviewProvider).indexOf(widget.initialKey).clamp(0, 1 << 20),
  );
  bool _zoomed = false;
  late bool _filters = widget.tool == ScanPageTool.filter;

  /// Filtrlar paneli ochiq paytidagi jonli ko'rinish (yopilganda bo'shatiladi).
  ScanLivePreview? _live;
  int? _liveKey;
  ScanEdit? _liveEdit;

  @override
  void initState() {
    super.initState();
    ref.read(scanReviewProvider.notifier).focus(_key);
    if (_filters) _openLive();
  }

  @override
  void dispose() {
    _closeLive();
    _pager.dispose();
    super.dispose();
  }

  void _openLive() {
    _live ??= ScanLivePreview(ref.read(scanPreviewEngineProvider))..addListener(_onLive);
  }

  void _closeLive() {
    _live
      ?..removeListener(_onLive)
      ..dispose();
    _live = null;
    _liveKey = null;
    _liveEdit = null;
  }

  void _onLive() {
    if (mounted) setState(() {});
  }

  /// Ko'rib turilgan sahifa yoki uning tahriri o'zgarsa — jonli ko'rinish qayta hisoblanadi.
  void _syncLive(ReviewPage page) {
    final live = _live;
    if (live == null || (_liveKey == page.key && _liveEdit == page.edit)) return;
    _liveKey = page.key;
    _liveEdit = page.edit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_live, live)) unawaited(live.show(page));
    });
  }

  void _toggleFilters() {
    setState(() {
      _filters = !_filters;
      if (_filters) {
        _openLive();
      } else {
        _closeLive();
      }
    });
  }

  void _applyAll(ScanFilter filter) {
    final l = AppLocalizations.of(context);
    final n = ref.read(scanReviewProvider.notifier).setFilterAll(filter, first: _key);
    if (n > 0) showSnack(context, l.scannerFilterAllDone);
  }

  void _delete(ScanReviewState st) {
    final i = st.indexOf(_key);
    if (i < 0) return;
    // Keyingi (oxirgisi bo'lsa — oldingi) sahifaga o'tiladi.
    final next = i + 1 < st.pages.length ? st.pages[i + 1] : (i > 0 ? st.pages[i - 1] : null);
    removeScanPage(context, ref, _key);
    if (next == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _key = next.key;
      _zoomed = false;
    });
    ref.read(scanReviewProvider.notifier).focus(next.key);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final st = ref.watch(scanReviewProvider);
    final index = st.indexOf(_key);
    final desk = DocPalette.desk(cs);
    if (st.pages.isEmpty || index < 0) {
      // Sahifa yo'q (o'chirildi yoki ko'rib chiqish yopildi).
      return Scaffold(backgroundColor: desk, appBar: AppBar());
    }
    // Tartib o'zgargan bo'lsa (qaytarish, o'chirish) — ko'rsatkich shu sahifada qoladi.
    if (_pager.hasClients && (_pager.page?.round() ?? index) != index) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pager.hasClients) _pager.jumpToPage(index);
      });
    }
    final page = st.pages[index];
    _syncLive(page);
    final ctrl = ref.read(scanReviewProvider.notifier);
    final reader = ref.watch(scanTextReaderProvider);
    final panel = Theme.of(context).brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface;
    final allSame = st.pages.every((p) => p.edit.filter == page.edit.filter);
    return Scaffold(
      backgroundColor: desk,
      appBar: AppBar(
        backgroundColor: desk,
        surfaceTintColor: Colors.transparent,
        title: Text(l.scannerPageCounter(index + 1, st.pages.length)),
        centerTitle: true,
      ),
      body: PageView.builder(
        controller: _pager,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
        itemCount: st.pages.length,
        onPageChanged: (i) {
          if (i >= st.pages.length) return;
          final key = st.pages[i].key;
          setState(() {
            _key = key;
            _zoomed = false;
          });
          ctrl.focus(key);
        },
        itemBuilder: (_, i) {
          final p = st.pages[i];
          return _ZoomPage(
            key: ValueKey(p.key),
            page: p,
            live: p.key == _key ? _live?.previewFor(p.key, p.edit) : null,
            onZoom: (z) {
              if (z != _zoomed) setState(() => _zoomed = z);
            },
          );
        },
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: panel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [BoxShadow(color: cs.shadow.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, -4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MotionSize(
              duration: const Duration(milliseconds: 260),
              child: _filters
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: ScanFilterStrip(
                        value: page.edit.filter,
                        page: page.source,
                        thumbOf: (f) => _live?.thumb(page.key, f),
                        onChanged: (f) => ctrl.setFilter(page.key, f),
                        showApplyAll: st.pages.length > 1,
                        onApplyAll: allSame ? null : () => _applyAll(page.edit.filter),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            ScanPreviewBar(
              color: Colors.transparent,
              actions: [
                ScanPreviewAction(
                  icon: AppIcons.crop,
                  label: l.scannerToolCrop,
                  onPressed: () => unawaited(ScanCropScreen.open(context, page.key)),
                ),
                ScanPreviewAction(
                  glyph: (color, size) => ScanGlyphIcon(ScanGlyph.filter, color: color, size: size),
                  label: l.scannerToolFilter,
                  selected: _filters,
                  onPressed: _toggleFilters,
                ),
                ScanPreviewAction(
                  key: const ValueKey('scan-tool-edit'),
                  icon: AppIcons.pen,
                  label: l.scannerEditorTool,
                  onPressed: () => unawaited(ScanEditScreen.open(context, page.key)),
                ),
                ScanPreviewAction(
                  icon: AppIcons.rotateRight,
                  label: l.scannerPageRotate,
                  onPressed: () => ctrl.rotate(page.key),
                ),
                if (reader.available)
                  ScanPreviewAction(
                    glyph: (color, size) => ScanGlyphIcon(ScanGlyph.text, color: color, size: size),
                    label: l.scannerToolText,
                    onPressed: () => unawaited(ScanTextScreen.open(context, page.key)),
                  ),
                ScanPreviewAction(
                  icon: AppIcons.delete,
                  label: l.scannerPageDelete,
                  destructive: true,
                  onPressed: () => _delete(st),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bitta sahifa: chimchilab kattalashtiriladi, ikki marta bosilsa 2,5× / asli.
/// Tahrir fonda tayyorlanayotgan bo'lsa — burchakda kichik aylana.
class _ZoomPage extends StatefulWidget {
  const _ZoomPage({super.key, required this.page, required this.live, required this.onZoom});

  final ReviewPage page;
  final ui.Image? live;
  final ValueChanged<bool> onZoom;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> with SingleTickerProviderStateMixin {
  final _zoom = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  Animation<Matrix4>? _tween;
  Offset _tapAt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final t = _tween;
      if (t != null) _zoom.value = t.value;
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _zoom.dispose();
    super.dispose();
  }

  bool get _isZoomed => _zoom.value.getMaxScaleOnAxis() > 1.01;

  void _toggle() {
    final target = _isZoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-_tapAt.dx * 1.5, -_tapAt.dy * 1.5, 0, 1)
            ..scaleByDouble(2.5, 2.5, 1, 1));
    widget.onZoom(!_isZoomed);
    if (reduceMotionOf(context)) {
      _zoom.value = target;
      return;
    }
    _tween = Matrix4Tween(
      begin: _zoom.value,
      end: target,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    unawaited(_anim.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.page;
    final live = widget.live;
    final reduce = reduceMotionOf(context);
    // Jonli ko'rinish faqat to'liq natija tayyor bo'lmaguncha (u aniqroq).
    final showLive = live != null && p.pending;
    return GestureDetector(
      onDoubleTapDown: (d) => _tapAt = d.localPosition,
      onDoubleTap: _toggle,
      child: InteractiveViewer(
        transformationController: _zoom,
        minScale: 1,
        maxScale: 5,
        onInteractionEnd: (_) => widget.onZoom(_isZoomed),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ScanPageImage(page: p.image, turns: p.turns, sharpness: 1.25, live: showLive ? live : null),
              PositionedDirectional(
                end: 4,
                bottom: 4,
                child: AnimatedOpacity(
                  opacity: p.pending && !showLive ? 1 : 0,
                  duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
                  child: p.pending && !showLive ? const _Working() : const SizedBox.square(dimension: 30),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: cs.shadow.withValues(alpha: 0.14), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: const Padding(
          padding: EdgeInsets.all(7),
          child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      ),
    );
  }
}
