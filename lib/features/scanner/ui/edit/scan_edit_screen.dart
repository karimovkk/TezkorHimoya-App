import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_live_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/edit/scan_edit_sheets.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/edit/scan_overlay_painter.dart';

/// Tahrir asboblari (CamScanner'dagi "Tahrirlash").
enum ScanEditTool { select, pen, marker, erase, rect, arrow, text, sign, watermark, adjust }

/// Sahifani tahrirlash (2026-11-24, egasi: "CamScanner'dagidek to'liq"): qalam, marker, o'chirg'ich,
/// ramka, o'q, matn, imzo, suv belgisi va sozlash (yorqinlik, kontrast). Asl skan o'zgarmaydi — qatlam
/// "Qo'llash"da sahifaga yoziladi, saqlashda piksellarga pishiriladi. "Ortga" / "Qaytarish" — har qadam.
/// Belgilarni "Tanlash" bilan surish, ikki barmoq bilan kattalashtirish va burish mumkin.
class ScanEditScreen extends ConsumerStatefulWidget {
  const ScanEditScreen({super.key, required this.pageKey, this.tool = ScanEditTool.pen});

  final int pageKey;
  final ScanEditTool tool;

  static Future<void> open(BuildContext context, int pageKey, {ScanEditTool tool = ScanEditTool.pen}) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => ScanEditScreen(pageKey: pageKey, tool: tool),
        ),
      );

  @override
  ConsumerState<ScanEditScreen> createState() => _ScanEditScreenState();
}

class _ScanEditScreenState extends ConsumerState<ScanEditScreen> {
  late ScanOverlayDraft _draft;
  late ScanEditTool _tool = widget.tool;
  int _ink = ScanInks.blue;
  double _width = 0.006;
  int? _selected;
  final _signs = <String, ui.Image>{};
  ScanLivePreview? _live;

  // Joriy imo-ishora.
  Offset? _start;
  ScanMark? _startMark;
  double _startAngle = 0;

  @override
  void initState() {
    super.initState();
    final page = ref.read(scanReviewProvider).pageOf(widget.pageKey);
    _draft = ScanOverlayDraft(page?.edit.overlay ?? ScanOverlay.empty);
    for (final m in _draft.overlay.marks) {
      if (m is ScanSignMark) unawaited(_loadSign(m.path));
    }
    if (page != null) {
      _live = ScanLivePreview(ref.read(scanPreviewEngineProvider))..addListener(_onLive);
      unawaited(_live!.show(page));
    }
    if (_tool == ScanEditTool.marker) _ink = ScanInks.yellow;
    WidgetsBinding.instance.addPostFrameCallback((_) => _openToolSheet(_tool));
  }

  void _onLive() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _live
      ?..removeListener(_onLive)
      ..dispose();
    for (final i in _signs.values) {
      i.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSign(String path) async {
    if (_signs.containsKey(path)) return;
    try {
      final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
      final frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _signs[path] = frame.image);
    } catch (_) {}
  }

  ScanOverlay get _o => _draft.overlay;

  void _push(ScanOverlay next) => setState(() => _draft.push(next));

  // ── Asbob tanlash ──
  Future<void> _pickTool(ScanEditTool t) async {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _tool = t;
      _selected = null;
      if (t == ScanEditTool.marker) {
        _ink = ScanInks.yellow;
        _width = 0.03;
      } else if (t == ScanEditTool.erase) {
        _width = 0.03;
      } else if (t == ScanEditTool.pen || t == ScanEditTool.rect || t == ScanEditTool.arrow) {
        if (_ink == ScanInks.yellow) _ink = ScanInks.blue;
        _width = 0.006;
      }
    });
    await _openToolSheet(t);
  }

  /// Oyna bilan ishlaydigan asboblar: matn, imzo, suv belgisi.
  Future<void> _openToolSheet(ScanEditTool t) async {
    switch (t) {
      case ScanEditTool.text:
        final text = await showScanTextSheet(context);
        if (text == null || !mounted) return;
        final id = _o.nextId;
        _push(
          _o.added(
            ScanTextMark(
              id: id,
              text: text,
              argb: _ink == ScanInks.yellow ? ScanInks.ink : _ink,
              size: 0.045,
              cx: 0.5,
              cy: 0.5,
            ),
          ),
        );
        setState(() {
          _selected = id;
          _tool = ScanEditTool.select;
        });
      case ScanEditTool.sign:
        final drawn = await showScanSignatureSheet(context);
        if (drawn == null || !mounted) return;
        final path = await ref.read(scanReviewProvider.notifier).adoptSignature(drawn.path);
        try {
          await File(drawn.path).delete();
        } catch (_) {}
        if (path == null || !mounted) return;
        await _loadSign(path);
        final id = _o.nextId;
        _push(_o.added(ScanSignMark(id: id, path: path, aspect: drawn.aspect, cx: 0.62, cy: 0.8, width: 0.34)));
        setState(() {
          _selected = id;
          _tool = ScanEditTool.select;
        });
      case ScanEditTool.watermark:
        final wm = await showScanWatermarkSheet(context, current: _o.watermark);
        if (wm == null || !mounted) return;
        _push(_o.withWatermark(wm.isEmpty ? null : wm));
      default:
        break;
    }
  }

  // ── Imo-ishoralar (sahifa ulushida) ──
  Offset _norm(Offset local, Size size) =>
      Offset((local.dx / size.width).clamp(0.0, 1.0), (local.dy / size.height).clamp(0.0, 1.0));

  void _onStart(ScaleStartDetails d, Size size) {
    final p = _norm(d.localFocalPoint, size);
    _start = p;
    switch (_tool) {
      case ScanEditTool.pen || ScanEditTool.marker || ScanEditTool.erase:
        final kind = switch (_tool) {
          ScanEditTool.marker => ScanStrokeKind.marker,
          ScanEditTool.erase => ScanStrokeKind.erase,
          _ => ScanStrokeKind.pen,
        };
        final id = _o.nextId;
        _draft.begin();
        _draft.preview(_o.added(ScanStroke(id: id, kind: kind, argb: _ink, width: _width, points: [p.dx, p.dy])));
        _selected = id;
      case ScanEditTool.rect || ScanEditTool.arrow:
        final id = _o.nextId;
        _draft.begin();
        _draft.preview(
          _o.added(
            ScanShape(
              id: id,
              kind: _tool == ScanEditTool.rect ? ScanShapeKind.rect : ScanShapeKind.arrow,
              argb: _ink,
              width: _width,
              x0: p.dx,
              y0: p.dy,
              x1: p.dx,
              y1: p.dy,
            ),
          ),
        );
        _selected = id;
      case ScanEditTool.select:
        final hit = _o.hitTest(p.dx, p.dy, size.height / size.width, slop: 0.03);
        _selected = hit;
        _startMark = hit == null ? null : _o.markOf(hit);
        _startAngle = _startMark is ScanPlacedMark ? (_startMark! as ScanPlacedMark).angle : 0;
        if (hit != null) _draft.begin();
      default:
        break;
    }
    setState(() {});
  }

  void _onUpdate(ScaleUpdateDetails d, Size size) {
    final p = _norm(d.localFocalPoint, size);
    final id = _selected;
    if (id == null) return;
    switch (_tool) {
      case ScanEditTool.pen || ScanEditTool.marker || ScanEditTool.erase:
        _draft.preview(
          _o.updated(id, (m) {
            final s = m as ScanStroke;
            return ScanStroke(id: s.id, kind: s.kind, argb: s.argb, width: s.width, points: [...s.points, p.dx, p.dy]);
          }),
        );
      case ScanEditTool.rect || ScanEditTool.arrow:
        _draft.preview(_o.updated(id, (m) => (m as ScanShape).withPoints(m.x0, m.y0, p.dx, p.dy)));
      case ScanEditTool.select:
        final base = _startMark;
        final start = _start;
        if (base == null || start == null) return;
        final dx = p.dx - start.dx, dy = p.dy - start.dy;
        _draft.preview(
          _o.updated(id, (_) {
            if (base is ScanPlacedMark) {
              return base.placed(
                cx: base.cx + dx,
                cy: base.cy + dy,
                scale: d.scale.clamp(0.2, 6.0),
                angle: _startAngle + d.rotation,
              );
            }
            return base.moved(dx, dy);
          }),
        );
      default:
        return;
    }
    setState(() {});
  }

  void _onEnd(ScaleEndDetails d) {
    if (_tool == ScanEditTool.rect || _tool == ScanEditTool.arrow) {
      final m = _selected == null ? null : _o.markOf(_selected!);
      if (m is ScanShape && (m.x1 - m.x0).abs() < 0.01 && (m.y1 - m.y0).abs() < 0.01) {
        _draft.rollback();
        _selected = null;
        setState(() {});
        return;
      }
    }
    _draft.commit();
    if (_tool != ScanEditTool.select) _selected = null;
    _start = null;
    _startMark = null;
    setState(() {});
  }

  void _apply() {
    ref.read(scanReviewProvider.notifier).setOverlay(widget.pageKey, _o);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final desk = DocPalette.desk(cs);
    final page = ref.watch(scanReviewProvider.select((s) => s.pageOf(widget.pageKey)));
    final image = page == null ? null : _live?.previewFor(page.key, page.edit);
    final selectedMark = _selected == null ? null : _o.markOf(_selected!);
    return PopScope(
      canPop: !_draft.changed,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final leave = await confirmDialog(
          context,
          title: l.scannerEditorDiscardTitle,
          message: l.scannerEditorDiscardLead,
          confirmLabel: l.scannerDiscard,
          danger: true,
        );
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: desk,
        appBar: AppBar(
          backgroundColor: desk,
          surfaceTintColor: Colors.transparent,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(l.scannerEditorTitle),
          ),
          actions: [
            IconButton(
              tooltip: l.scannerEditorUndo,
              onPressed: _draft.canUndo ? () => setState(() => _draft.undo()) : null,
              icon: const Icon(AppIcons.undo),
            ),
            IconButton(
              tooltip: l.scannerEditorRedo,
              onPressed: _draft.canRedo ? () => setState(() => _draft.redo()) : null,
              icon: const Icon(AppIcons.redo),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilledButton(
                key: const ValueKey('scan-edit-apply'),
                style: FilledButton.styleFrom(minimumSize: const Size(48, 40)),
                onPressed: _apply,
                child: Text(l.scannerEditorApply),
              ),
            ),
          ],
        ),
        body: page == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Center(
                  child: image == null
                      ? const CircularProgressIndicator()
                      : _Canvas(
                          image: image,
                          turns: page.turns,
                          overlay: _o,
                          signs: _signs,
                          selected: _tool == ScanEditTool.select ? _selected : null,
                          onStart: _onStart,
                          onUpdate: _onUpdate,
                          onEnd: _onEnd,
                        ),
                ),
              ),
        bottomNavigationBar: _Panel(
          tool: _tool,
          ink: _ink,
          width: _width,
          adjust: _o.adjust,
          selected: selectedMark,
          onTool: (t) => unawaited(_pickTool(t)),
          onInk: (c) => setState(() {
            _ink = c;
            final m = selectedMark;
            if (m is ScanTextMark) _push(_o.updated(m.id, (_) => m.copyWith(argb: c)));
            if (m is ScanSignMark) _push(_o.updated(m.id, (_) => m.withTint(c)));
          }),
          onWidth: (w) => setState(() => _width = w),
          onAdjust: (a) => setState(() => _draft.preview(_o.withAdjust(a))),
          onAdjustEnd: () => setState(_draft.commit),
          onDelete: selectedMark == null
              ? null
              : () {
                  _push(_o.removed(selectedMark.id));
                  setState(() => _selected = null);
                },
        ),
      ),
    );
  }
}

/// Sahifa va uning ustidagi qatlam (sahifa nisbatida, ekranga sig'adi).
class _Canvas extends StatelessWidget {
  const _Canvas({
    required this.image,
    required this.turns,
    required this.overlay,
    required this.signs,
    required this.selected,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final ui.Image image;
  final int turns;
  final ScanOverlay overlay;
  final Map<String, ui.Image> signs;
  final int? selected;
  final void Function(ScaleStartDetails, Size) onStart;
  final void Function(ScaleUpdateDetails, Size) onUpdate;
  final ValueChanged<ScaleEndDetails> onEnd;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final odd = turns.isOdd;
    final aspect = odd ? image.height / image.width : image.width / image.height;
    final adjust = overlay.adjust;
    Widget picture = RotatedBox(
      quarterTurns: turns,
      child: RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
    );
    if (adjust.hasTone) picture = ColorFiltered(colorFilter: ColorFilter.matrix(adjust.toneMatrix()), child: picture);
    return AspectRatio(
      aspectRatio: aspect,
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 6)),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            return GestureDetector(
              key: const ValueKey('scan-edit-canvas'),
              behavior: HitTestBehavior.opaque,
              onScaleStart: (d) => onStart(d, size),
              onScaleUpdate: (d) => onUpdate(d, size),
              onScaleEnd: onEnd,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  picture,
                  CustomPaint(
                    painter: ScanOverlayPainter(
                      overlay: overlay,
                      signs: signs,
                      selected: selected,
                      selectColor: cs.primary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Pastki panel: asbob sozlamalari (rang, qalinlik, sozlash slayderlari, belgini o'chirish) va
/// bitta qatordagi asboblar (suriladi, oxiri so'nadi).
class _Panel extends StatelessWidget {
  const _Panel({
    required this.tool,
    required this.ink,
    required this.width,
    required this.adjust,
    required this.selected,
    required this.onTool,
    required this.onInk,
    required this.onWidth,
    required this.onAdjust,
    required this.onAdjustEnd,
    required this.onDelete,
  });

  final ScanEditTool tool;
  final int ink;
  final double width;
  final ScanAdjust adjust;
  final ScanMark? selected;
  final ValueChanged<ScanEditTool> onTool;
  final ValueChanged<int> onInk;
  final ValueChanged<double> onWidth;
  final ValueChanged<ScanAdjust> onAdjust;
  final VoidCallback onAdjustEnd;
  final VoidCallback? onDelete;

  static (IconData, String) of(AppLocalizations l, ScanEditTool t) => switch (t) {
    ScanEditTool.select => (AppIcons.handPointing, l.scannerEditorSelect),
    ScanEditTool.pen => (AppIcons.pen, l.scannerEditorPen),
    ScanEditTool.marker => (AppIcons.highlighter, l.scannerEditorMarker),
    ScanEditTool.erase => (AppIcons.eraser, l.scannerEditorErase),
    ScanEditTool.rect => (AppIcons.square, l.scannerEditorRect),
    ScanEditTool.arrow => (AppIcons.arrowUpRight, l.scannerEditorArrow),
    ScanEditTool.text => (AppIcons.textT, l.scannerEditorText),
    ScanEditTool.sign => (AppIcons.signature, l.scannerEditorSign),
    ScanEditTool.watermark => (AppIcons.drop, l.scannerEditorWatermark),
    ScanEditTool.adjust => (AppIcons.sliders, l.scannerEditorAdjust),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final panel = theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface;
    final drawing = {ScanEditTool.pen, ScanEditTool.marker, ScanEditTool.rect, ScanEditTool.arrow}.contains(tool);
    final colorable = selected is ScanTextMark || selected is ScanSignMark;
    final palette = tool == ScanEditTool.marker
        ? const [ScanInks.yellow, ScanInks.blue, ScanInks.red]
        : ScanInks.annotate;
    Widget options;
    if (tool == ScanEditTool.adjust) {
      options = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Slider(
            label: l.scannerEditorBrightness,
            value: adjust.brightness,
            onChanged: (v) => onAdjust(adjust.copyWith(brightness: v)),
            onEnd: onAdjustEnd,
          ),
          _Slider(
            label: l.scannerEditorContrast,
            value: adjust.contrast,
            onChanged: (v) => onAdjust(adjust.copyWith(contrast: v)),
            onEnd: onAdjustEnd,
          ),
        ],
      );
    } else if (drawing || tool == ScanEditTool.erase || colorable) {
      options = Row(
        children: [
          if (tool != ScanEditTool.erase)
            for (final c in palette) _Swatch(color: Color(c), selected: c == ink, onTap: () => onInk(c)),
          if (!colorable) ...[
            const Spacer(),
            for (final w
                in tool == ScanEditTool.marker || tool == ScanEditTool.erase
                    ? const [0.02, 0.03, 0.05]
                    : const [0.004, 0.006, 0.01])
              _Thickness(value: w, selected: (w - width).abs() < 1e-6, onTap: () => onWidth(w)),
          ] else
            const Spacer(),
          if (onDelete != null)
            IconButton(
              tooltip: l.scannerPageDelete,
              onPressed: onDelete,
              icon: Icon(AppIcons.delete, color: cs.error),
            ),
        ],
      );
    } else if (tool == ScanEditTool.select) {
      options = Row(
        children: [
          Expanded(
            child: Text(
              onDelete == null ? l.scannerEditorSelectHint : l.scannerEditorSelectedHint,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: l.scannerPageDelete,
              onPressed: onDelete,
              icon: Icon(AppIcons.delete, color: cs.error),
            ),
        ],
      );
    } else {
      options = const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [BoxShadow(color: cs.shadow.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: motionDurationOf(context, const Duration(milliseconds: 200)),
              child: Padding(key: ValueKey(tool), padding: const EdgeInsets.fromLTRB(16, 10, 8, 0), child: options),
            ),
            SizedBox(
              height: 78,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => const LinearGradient(
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0, 0.9, 1],
                ).createShader(r),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(8, 6, 24, 6),
                  children: [
                    for (final t in ScanEditTool.values)
                      _ToolButton(
                        key: ValueKey('scan-edit-tool-${t.name}'),
                        icon: of(l, t).$1,
                        label: of(l, t).$2,
                        selected: t == tool,
                        onTap: () => onTool(t),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({super.key, required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = selected ? cs.primary : cs.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: motionDurationOf(context, const Duration(milliseconds: 180)),
          width: 72,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? cs.primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkResponse(
      onTap: onTap,
      radius: 24,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: AnimatedContainer(
            duration: motionDurationOf(context, const Duration(milliseconds: 160)),
            width: selected ? 30 : 24,
            height: selected ? 30 : 24,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 3 : 1),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thickness extends StatelessWidget {
  const _Thickness({required this.value, required this.selected, required this.onTap});

  final double value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = (value * 700).clamp(4.0, 22.0);
    return InkResponse(
      onTap: onTap,
      radius: 24,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: math.max(d, 6),
            height: math.max(d, 6),
            decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? cs.primary : cs.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({required this.label, required this.value, required this.onChanged, required this.onEnd});

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(label, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(-1.0, 1.0),
            min: -1,
            max: 1,
            onChanged: onChanged,
            onChangeEnd: (_) => onEnd(),
          ),
        ),
      ],
    );
  }
}
