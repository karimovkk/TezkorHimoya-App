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
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_live_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_controller.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/edit/scan_edit_sheets.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/edit/scan_overlay_painter.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_crop_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/scan_text_screen.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_filter_strip.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_image.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_tool_glyph.dart';

/// Studiyadagi asboblar (bitta qatorda, tartib bilan).
enum StudioTool {
  filter,
  crop,
  rotate,
  pen,
  marker,
  erase,
  rect,
  arrow,
  text,
  sign,
  watermark,
  adjust,
  select,
  ocr,
  add,
  delete,
}

/// Rasmga olingandan keyingi tahrir studiyasi (2026-11-24, egasi: "rasmga olinadi → kesilib ekran o'rtasiga
/// chiqadi → to'g'ridan-to'g'ri o'sha joyda tahrirlash, boshqa joyga tushmasin, animatsiyalari bilan"):
/// olingan sahifa kattadan kichrayib o'rtaga "tushadi", ustidan ko'k skan chizig'i o'tadi va burchaklar
/// yonadi, pastdan asboblar paneli ko'tariladi (har asbob navbat bilan). Hamma tahrir shu yerda: filtr
/// (jonli eskizlar), kesish, burish (aylanib joyiga tushadi), qalam, marker, o'chirg'ich, ramka, o'q, matn,
/// imzo, suv belgisi, sozlash, tanlash (surish, kattalashtirish, burish), matnni olish, sahifa qo'shish,
/// o'chirish. Har o'zgarish darhol sahifaga yoziladi — "Qo'llash" yo'q; "Ortga"/"Qaytarish" — sahifa
/// tarixi. Bir necha sahifada yonga surib almashtiriladi; "Barcha sahifalar" — hujjat ko'rinishi.
class ScanStudio extends ConsumerStatefulWidget {
  const ScanStudio({
    super.key,
    required this.initialKey,
    required this.pending,
    required this.saving,
    required this.onSave,
    required this.onPages,
    required this.onAdd,
    required this.onDelete,
  });

  /// Ochilgandagi sahifa (null — birinchisi, hali kelmagan bo'lsa — kutadi).
  final int? initialKey;

  /// Hali kelmagan varaqlar (rasm tayyorlanmoqda).
  final int pending;
  final bool saving;
  final VoidCallback? onSave;
  final VoidCallback onPages;
  final VoidCallback? onAdd;
  final void Function(int key) onDelete;

  @override
  ConsumerState<ScanStudio> createState() => _ScanStudioState();
}

class _ScanStudioState extends ConsumerState<ScanStudio> with TickerProviderStateMixin {
  int? _key;
  int _known = 0;
  StudioTool _tool = StudioTool.filter;
  int _ink = ScanInks.blue;
  double _width = 0.006;
  int? _selected;
  int _dir = 1;

  /// Imo-ishora davomidagi qatlam (qo'yib yuborilganda sahifaga yoziladi).
  ScanOverlay? _drag;
  Offset? _start;
  ScanMark? _startMark;
  double _startAngle = 0;

  /// Tekislash: element markazi sahifa o'rtasiga (x / y) yoki burilishi 0°/90° ga yopishdi — yo'naltiruvchi
  /// chiziqlar chiziladi, yopishgan lahzada yengil tebranish.
  bool _snapX = false, _snapY = false, _snapA = false;

  /// Burchak dastagi (kattalashtirish va burish): boshlanishdagi markaz va barmoq vektori (piksel).
  Offset? _handleCenter;
  Offset? _handleStart;

  /// Dastak ushlanib turibdi — sahifadagi imo-ishora e'tiborsiz.
  bool _handleActive = false;
  bool _handleScales = true;

  final _signs = <String, ui.Image>{};
  ScanLivePreview? _live;
  int? _liveKey;
  ScanEdit? _liveEdit;

  /// Sahifa kelishi: kichrayib o'rtaga tushish, skan chizig'i, burchaklar.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  /// Pastki panel (bir marta ko'tariladi, asboblar navbat bilan).
  late final AnimationController _panel = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  /// Burish: yangi holat chorak burilishdan joyiga aylanadi.
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  /// Sahifa kutilayotgandagi "qog'oz" yaltirashi.
  late final AnimationController _wait = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    _key = widget.initialKey;
    _live = ScanLivePreview(ref.read(scanPreviewEngineProvider))..addListener(_onLive);
    _spin.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = reduceMotionOf(context);
    if (reduce) {
      _enter.value = 1;
      _panel.value = 1;
      _wait.stop();
    } else if (!_wait.isAnimating && _known == 0) {
      unawaited(_wait.repeat());
    }
  }

  @override
  void dispose() {
    _live
      ?..removeListener(_onLive)
      ..dispose();
    for (final i in _signs.values) {
      i.dispose();
    }
    _holdTimer?.cancel();
    _enter.dispose();
    _panel.dispose();
    _spin.dispose();
    _wait.dispose();
    super.dispose();
  }

  void _onLive() {
    if (!mounted) return;
    setState(() {});
    _maybeRelease();
  }

  /// Sahifa keldi, tiniq ko'rinishi hali tayyorlanmoqda — "qog'oz" kutish ko'rinishi turadi (≤ 3 s).
  bool _holding = false;
  Timer? _holdTimer;

  void _maybeRelease() {
    if (!_holding) return;
    final k = _key;
    final p = k == null ? null : ref.read(scanReviewProvider).pageOf(k);
    if (p != null && _live?.previewFor(p.key, p.edit) != null) _release();
  }

  /// Kelish: asl surat o'rtaga tushadi, skan chizig'i o'tgan joy tiniq ko'rinishga almashadi.
  void _release() {
    if (!_holding || !mounted) return;
    _holding = false;
    _holdTimer?.cancel();
    _wait.stop();
    setState(() {});
    unawaited(HapticFeedback.lightImpact());
    unawaited(_enter.forward(from: 0));
    if (_panel.value < 1) {
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (mounted) unawaited(_panel.forward());
      });
    }
  }

  bool get _reduce => reduceMotionOf(context);

  // ── Sahifalar ──

  /// Yangi sahifa keldi (birinchi skan yoki "Sahifa qo'shish") — o'shanga o'tib, kelish animatsiyasi.
  void _arrived(ReviewPage page) {
    _key = page.key;
    _drag = null;
    _selected = null;
    ref.read(scanReviewProvider.notifier).focus(page.key);
    if (_reduce) {
      _wait.stop();
      _enter.value = 1;
      _panel.value = 1;
      return;
    }
    _enter.value = 0;
    _holding = true;
    if (!_wait.isAnimating) unawaited(_wait.repeat());
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(seconds: 3), _release);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeRelease());
  }

  void _goTo(ScanReviewState st, int delta) {
    final i = st.indexOf(_key ?? -1);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= st.pages.length) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _dir = delta;
      _key = st.pages[j].key;
      _drag = null;
      _selected = null;
    });
    ref.read(scanReviewProvider.notifier).focus(_key!);
  }

  void _syncLive(ReviewPage page) {
    final live = _live;
    if (live == null || (_liveKey == page.key && _liveEdit == page.edit)) return;
    _liveKey = page.key;
    _liveEdit = page.edit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_live, live)) unawaited(live.show(page));
    });
  }

  Future<void> _loadSigns(ScanOverlay o) async {
    for (final m in o.marks) {
      if (m is! ScanSignMark || _signs.containsKey(m.path)) continue;
      try {
        final codec = await ui.instantiateImageCodec(await File(m.path).readAsBytes());
        final frame = await codec.getNextFrame();
        if (!mounted) {
          frame.image.dispose();
          return;
        }
        setState(() => _signs[m.path] = frame.image);
      } catch (_) {}
    }
  }

  // ── Qatlam ──

  ScanOverlay _overlayOf(ReviewPage p) => _drag ?? p.edit.overlay;

  void _commit(ReviewPage p, ScanOverlay next) {
    _drag = null;
    if (next != p.edit.overlay) ref.read(scanReviewProvider.notifier).setOverlay(p.key, next);
    setState(() {});
  }

  // ── Asboblar ──

  Future<void> _pick(StudioTool t, ReviewPage page, ScanReviewState st) async {
    unawaited(HapticFeedback.selectionClick());
    final ctrl = ref.read(scanReviewProvider.notifier);
    switch (t) {
      case StudioTool.crop:
        await ScanCropScreen.open(context, page.key);
        return;
      case StudioTool.rotate:
        ctrl.rotate(page.key);
        if (!_reduce) unawaited(_spin.forward(from: 0));
        return;
      case StudioTool.ocr:
        await ScanTextScreen.open(context, page.key);
        return;
      case StudioTool.add:
        widget.onAdd?.call();
        return;
      case StudioTool.delete:
        final i = st.indexOf(page.key);
        final next = i + 1 < st.pages.length ? st.pages[i + 1] : (i > 0 ? st.pages[i - 1] : null);
        widget.onDelete(page.key);
        setState(() {
          _key = next?.key;
          _selected = null;
        });
        return;
      default:
        break;
    }
    setState(() {
      _tool = t;
      _selected = null;
      if (t == StudioTool.marker) {
        _ink = ScanInks.yellow;
        _width = 0.03;
      } else if (t == StudioTool.erase) {
        _width = 0.03;
      } else if (t == StudioTool.pen || t == StudioTool.rect || t == StudioTool.arrow) {
        if (_ink == ScanInks.yellow) _ink = ScanInks.blue;
        _width = 0.006;
      }
    });
    final o = page.edit.overlay;
    if (!mounted) return;
    switch (t) {
      case StudioTool.text:
        final text = await showScanTextSheet(context);
        if (text == null || !mounted) return;
        final id = o.nextId;
        final argb = _ink == ScanInks.yellow ? ScanInks.ink : _ink;
        _commit(page, o.added(ScanTextMark(id: id, text: text, argb: argb, size: 0.045, cx: 0.5, cy: 0.5)));
        setState(() {
          _selected = id;
          _tool = StudioTool.select;
        });
      case StudioTool.sign:
        final drawn = await showScanSignatureSheet(context);
        if (drawn == null || !mounted) return;
        final path = await ctrl.adoptSignature(drawn.path);
        try {
          await File(drawn.path).delete();
        } catch (_) {}
        if (path == null || !mounted) return;
        final fresh = ref.read(scanReviewProvider).pageOf(page.key);
        if (fresh == null) return;
        final base = fresh.edit.overlay;
        final id = base.nextId;
        final next = base.added(ScanSignMark(id: id, path: path, aspect: drawn.aspect, cx: 0.62, cy: 0.8, width: 0.34));
        unawaited(_loadSigns(next));
        _commit(fresh, next);
        setState(() {
          _selected = id;
          _tool = StudioTool.select;
        });
      case StudioTool.watermark:
        final wm = await showScanWatermarkSheet(context, current: o.watermark);
        if (wm == null || !mounted) return;
        final fresh = ref.read(scanReviewProvider).pageOf(page.key);
        if (fresh == null) return;
        _commit(fresh, fresh.edit.overlay.withWatermark(wm.isEmpty ? null : wm));
      default:
        break;
    }
  }

  bool get _draws => const {
    StudioTool.pen,
    StudioTool.marker,
    StudioTool.erase,
    StudioTool.rect,
    StudioTool.arrow,
    StudioTool.select,
  }.contains(_tool);

  Offset _norm(Offset local, Size size) =>
      Offset((local.dx / size.width).clamp(0.0, 1.0), (local.dy / size.height).clamp(0.0, 1.0));

  void _onStart(ReviewPage page, ScaleStartDetails d, Size size) {
    if (_handleActive) return;
    final o = page.edit.overlay;
    final p = _norm(d.localFocalPoint, size);
    _start = p;
    switch (_tool) {
      case StudioTool.pen || StudioTool.marker || StudioTool.erase:
        final kind = switch (_tool) {
          StudioTool.marker => ScanStrokeKind.marker,
          StudioTool.erase => ScanStrokeKind.erase,
          _ => ScanStrokeKind.pen,
        };
        final id = o.nextId;
        _drag = o.added(ScanStroke(id: id, kind: kind, argb: _ink, width: _width, points: [p.dx, p.dy]));
        _selected = id;
      case StudioTool.rect || StudioTool.arrow:
        final id = o.nextId;
        _drag = o.added(
          ScanShape(
            id: id,
            kind: _tool == StudioTool.rect ? ScanShapeKind.rect : ScanShapeKind.arrow,
            argb: _ink,
            width: _width,
            x0: p.dx,
            y0: p.dy,
            x1: p.dx,
            y1: p.dy,
          ),
        );
        _selected = id;
      case StudioTool.select:
        final hit = o.hitTest(p.dx, p.dy, size.height / size.width, slop: 0.03);
        _selected = hit;
        _startMark = hit == null ? null : o.markOf(hit);
        _startAngle = _startMark is ScanPlacedMark ? (_startMark! as ScanPlacedMark).angle : 0;
      default:
        break;
    }
    setState(() {});
  }

  void _onUpdate(ReviewPage page, ScaleUpdateDetails d, Size size) {
    if (_handleActive) return;
    final p = _norm(d.localFocalPoint, size);
    final id = _selected;
    if (id == null) return;
    final o = _overlayOf(page);
    switch (_tool) {
      case StudioTool.pen || StudioTool.marker || StudioTool.erase:
        _drag = o.updated(id, (m) {
          final s = m as ScanStroke;
          return ScanStroke(id: s.id, kind: s.kind, argb: s.argb, width: s.width, points: [...s.points, p.dx, p.dy]);
        });
      case StudioTool.rect || StudioTool.arrow:
        _drag = o.updated(id, (m) => (m as ScanShape).withPoints(m.x0, m.y0, p.dx, p.dy));
      case StudioTool.select:
        final base = _startMark;
        final start = _start;
        if (base == null || start == null) return;
        final dx = p.dx - start.dx, dy = p.dy - start.dy;
        final moved = base is ScanPlacedMark
            ? base.placed(
                cx: base.cx + dx,
                cy: base.cy + dy,
                scale: d.scale.clamp(0.2, 6.0),
                angle: _startAngle + d.rotation,
              )
            : base.moved(dx, dy);
        final next = _snapped(moved, size);
        _drag = page.edit.overlay.updated(id, (_) => next);
      default:
        return;
    }
    setState(() {});
  }

  static const _snapTol = 0.018;
  static const _snapAngle = 5 * math.pi / 180;

  /// Element o'rtaga (x va y — ikkala tomonlama) va burilishi 0°/90°/180°/270° ga yaqinlashsa — yopishadi.
  ScanMark _snapped(ScanMark m, Size size, {bool position = true}) {
    final aspect = size.height / size.width;
    var out = m;
    var gx = false, gy = false, ga = false;
    if (out is ScanPlacedMark) {
      final a = out.angle;
      final q = (a / (math.pi / 2)).round() * (math.pi / 2);
      if ((a - q).abs() < _snapAngle && a != q) {
        out = out.placed(angle: q);
        ga = true;
      } else if (a == q) {
        ga = _snapA;
      }
    }
    if (position) {
      final b = out.boundsOn(aspect);
      var dx = 0.0, dy = 0.0;
      if ((b.cx - 0.5).abs() < _snapTol) {
        dx = 0.5 - b.cx;
        gx = true;
      }
      if ((b.cy - 0.5).abs() < _snapTol) {
        dy = 0.5 - b.cy;
        gy = true;
      }
      if (dx != 0 || dy != 0) out = out.moved(dx, dy);
    }
    if ((gx && !_snapX) || (gy && !_snapY) || (ga && !_snapA)) unawaited(HapticFeedback.selectionClick());
    _snapX = gx;
    _snapY = gy;
    _snapA = ga;
    return out;
  }

  void _clearSnap() {
    _snapX = _snapY = _snapA = false;
  }

  /// Burchak dastagi bosildi: [scales] — kattalashtirish ham (o'ng past), aks holda faqat burish (o'ng tepa).
  void _onHandleStart(ReviewPage page, Offset local, Size size, {required bool scales}) {
    final id = _selected;
    final m = id == null ? null : page.edit.overlay.markOf(id);
    if (m is! ScanPlacedMark) return;
    _handleActive = true;
    _startMark = m;
    _startAngle = m.angle;
    _handleScales = scales;
    _handleCenter = Offset(m.cx * size.width, m.cy * size.height);
    _handleStart = local - _handleCenter!;
  }

  void _onHandleUpdate(ReviewPage page, Offset local, Size size) {
    final base = _startMark;
    final c = _handleCenter, v0 = _handleStart;
    final id = _selected;
    if (base is! ScanPlacedMark || c == null || v0 == null || id == null || v0.distance < 1) return;
    final v = local - c;
    final scale = _handleScales ? (v.distance / v0.distance).clamp(0.2, 6.0) : 1.0;
    final angle = _startAngle + (v.direction - v0.direction);
    final next = _snapped(base.placed(scale: scale, angle: angle), size, position: false);
    setState(() => _drag = page.edit.overlay.updated(id, (_) => next));
  }

  void _onHandleEnd(ReviewPage page) {
    if (!_handleActive) return;
    _handleActive = false;
    _handleCenter = null;
    _handleStart = null;
    _startMark = null;
    _clearSnap();
    final d = _drag;
    if (d != null) _commit(page, d);
  }

  void _deleteSelected(ReviewPage page) {
    final id = _selected;
    if (id == null) return;
    unawaited(HapticFeedback.lightImpact());
    _selected = null;
    _commit(page, page.edit.overlay.removed(id));
  }

  // ── Sahifa menyusi (amal faqat shu sahifaga) ──

  Future<void> _pageMenu(ReviewPage page, ScanReviewState st) async {
    final l = AppLocalizations.of(context);
    final n = st.indexOf(page.key) + 1;
    if (n <= 0) return;
    final ocr = ref.read(scanTextReaderProvider).available;
    final act = await showSelectSheet<StudioTool?>(
      context,
      title: l.scannerPageTitle(n),
      options: [
        SelectOption(value: StudioTool.crop, label: l.scannerToolCrop, icon: AppIcons.crop),
        SelectOption(value: StudioTool.rotate, label: l.scannerPageRotate, icon: AppIcons.rotateRight),
        SelectOption(value: StudioTool.filter, label: l.scannerToolFilter, icon: AppIcons.filters),
        SelectOption(value: StudioTool.pen, label: l.scannerEditorTool, icon: AppIcons.pen),
        if (ocr) SelectOption(value: StudioTool.ocr, label: l.scannerEditorStudioOcr, icon: AppIcons.textT),
        if (page.edit.overlay.hasMarks)
          SelectOption(value: StudioTool.select, label: l.scannerEditorClearMarks, icon: AppIcons.eraser),
        SelectOption(value: StudioTool.delete, label: l.scannerPageDelete, icon: AppIcons.delete, destructive: true),
      ],
    );
    if (act == null || !mounted) return;
    // Menyu boshqa sahifadan ochilgan bo'lsa — avval o'sha sahifaga o'tiladi.
    if (_key != page.key) {
      setState(() {
        _key = page.key;
        _drag = null;
        _selected = null;
      });
      ref.read(scanReviewProvider.notifier).focus(page.key);
    }
    if (act == StudioTool.select) {
      final o = page.edit.overlay;
      _commit(page, ScanOverlay.empty.withAdjust(o.adjust));
      return;
    }
    await _pick(act, page, ref.read(scanReviewProvider));
  }

  void _onEnd(ReviewPage page) {
    if (_handleActive) return;
    final drag = _drag;
    _start = null;
    _startMark = null;
    _clearSnap();
    if (drag == null) {
      setState(() {});
      return;
    }
    if (_tool == StudioTool.rect || _tool == StudioTool.arrow) {
      final m = _selected == null ? null : drag.markOf(_selected!);
      if (m is ScanShape && (m.x1 - m.x0).abs() < 0.01 && (m.y1 - m.y0).abs() < 0.01) {
        setState(() {
          _drag = null;
          _selected = null;
        });
        return;
      }
    }
    if (_tool != StudioTool.select) _selected = null;
    _commit(page, drag);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final desk = DocPalette.desk(cs);
    final st = ref.watch(scanReviewProvider);
    final ctrl = ref.read(scanReviewProvider.notifier);

    // Yangi sahifa keldi — o'shanga o'tiladi (birinchi skan yoki qo'shilgani).
    if (st.pages.length > _known) {
      final arrived = _known > 0
          ? st.pages.last
          : (_key != null && st.indexOf(_key!) >= 0 ? st.pageOf(_key!)! : st.pages.first);
      _known = st.pages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _arrived(arrived));
      });
    } else if (st.pages.length < _known) {
      _known = st.pages.length;
    }
    var index = _key == null ? -1 : st.indexOf(_key!);
    if (index < 0 && st.pages.isNotEmpty && _known > 0) {
      index = 0;
      _key = st.pages.first.key;
    }
    final page = index < 0 ? null : st.pages[index];
    if (page != null) {
      _syncLive(page);
      unawaited(_loadSigns(page.edit.overlay));
    }
    final multi = st.pages.length > 1;

    return Scaffold(
      backgroundColor: desk,
      appBar: AppBar(
        backgroundColor: desk,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(multi && index >= 0 ? l.scannerPageCounter(index + 1, st.pages.length) : l.scannerReviewTitle),
        ),
        actions: [
          IconButton(
            key: const ValueKey('scan-studio-pages'),
            tooltip: l.scannerEditorStudioPages,
            onPressed: st.pages.isEmpty ? null : widget.onPages,
            icon: const Icon(AppIcons.layers),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilledButton(
              key: const ValueKey('scan-studio-save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: widget.onSave,
              child: widget.saving
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary),
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.scannerSavePdf)),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: page == null || _holding
                ? _Waiting(wait: _wait, label: l.scannerEditorStudioPreparing)
                : Column(
                    children: [
                      // Ortga / qaytarish — sahifa tarixi (filtr, kesish, burish, belgilar); o'ngda sahifalar.
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 16, 4),
                        child: Row(
                          children: [
                            _RoundButton(
                              tooltip: l.scannerEditorUndo,
                              icon: AppIcons.undo,
                              onPressed: page.canUndo ? () => ctrl.undoEdit(page.key) : null,
                            ),
                            const SizedBox(width: 4),
                            _RoundButton(
                              tooltip: l.scannerEditorRedo,
                              icon: AppIcons.redo,
                              onPressed: page.canRedo ? () => ctrl.redoEdit(page.key) : null,
                            ),
                            const SizedBox(width: 8),
                            // Har sahifa — o'z eskizi va o'z menyusi ("⋮"); amal faqat o'sha sahifaga.
                            Expanded(
                              child: _PageStrip(
                                pages: st.pages,
                                current: page.key,
                                menuLabel: l.scannerEditorPageMenu,
                                onTap: (p) {
                                  final j = st.indexOf(p.key);
                                  if (p.key == page.key || j < 0) return;
                                  _goTo(st, j - index);
                                },
                                onMenu: (p) => unawaited(_pageMenu(p, st)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          // Chizmayotganda yonga surish — boshqa sahifa.
                          onHorizontalDragEnd: _draws || !multi
                              ? null
                              : (d) {
                                  final v = d.primaryVelocity ?? 0;
                                  if (v.abs() < 250) return;
                                  _goTo(st, v < 0 ? 1 : -1);
                                },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                            child: AnimatedSwitcher(
                              duration: motionDurationOf(context, const Duration(milliseconds: 280)),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, a) {
                                final incoming = child.key == ValueKey(page.key);
                                final from = Offset((incoming ? 0.25 : -0.25) * _dir, 0);
                                return FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(begin: from, end: Offset.zero).animate(a),
                                    child: child,
                                  ),
                                );
                              },
                              child: _Stage(
                                key: ValueKey(page.key),
                                page: page,
                                image: _live?.previewFor(page.key, page.edit),
                                overlay: _overlayOf(page),
                                signs: _signs,
                                selected: _tool == StudioTool.select ? _selected : null,
                                enter: _enter,
                                spin: _spin,
                                draws: _draws,
                                onStart: (d, s) => _onStart(page, d, s),
                                onUpdate: (d, s) => _onUpdate(page, d, s),
                                onEnd: () => _onEnd(page),
                                guideX: _snapX,
                                guideY: _snapY,
                                guideAngle: _snapA,
                                selectedMark: _tool == StudioTool.select && _selected != null
                                    ? _overlayOf(page).markOf(_selected!)
                                    : null,
                                onHandleStart: (o, s, scales) => _onHandleStart(page, o, s, scales: scales),
                                onHandleUpdate: (o, s) => _onHandleUpdate(page, o, s),
                                onHandleEnd: () => _onHandleEnd(page),
                                onDeleteMark: () => _deleteSelected(page),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (page != null)
            _StudioPanel(
              anim: _panel,
              tool: _tool,
              page: page,
              st: st,
              ink: _ink,
              width: _width,
              selected: _selected == null ? null : _overlayOf(page).markOf(_selected!),
              live: _live,
              ocr: ref.watch(scanTextReaderProvider).available,
              canAdd: widget.onAdd != null,
              onTool: (t) => unawaited(_pick(t, page, st)),
              onFilter: (f) => ctrl.setFilter(page.key, f),
              onFilterAll: (f) {
                final n = ctrl.setFilterAll(f, first: page.key);
                if (n > 0) showSnack(context, l.scannerFilterAllDone);
              },
              onInk: (c) {
                setState(() => _ink = c);
                final m = _selected == null ? null : page.edit.overlay.markOf(_selected!);
                if (m is ScanTextMark) _commit(page, page.edit.overlay.updated(m.id, (_) => m.copyWith(argb: c)));
                if (m is ScanSignMark) _commit(page, page.edit.overlay.updated(m.id, (_) => m.withTint(c)));
              },
              onWidth: (w) => setState(() => _width = w),
              onAdjust: (a) => setState(() => _drag = page.edit.overlay.withAdjust(a)),
              onAdjustEnd: () {
                final d = _drag;
                if (d != null) _commit(page, d);
              },
              onDeleteMark: _selected == null
                  ? null
                  : () {
                      final id = _selected!;
                      _selected = null;
                      _commit(page, page.edit.overlay.removed(id));
                    },
            ),
        ],
      ),
    );
  }
}

/// Sahifa sahnasi: kelish animatsiyasi (kattadan o'rtaga tushadi, soya o'sadi), ko'k skan chizig'i va
/// burchak belgilari, burish aylanishi; ustida tahrir qatlami.
class _Stage extends StatelessWidget {
  const _Stage({
    super.key,
    required this.page,
    required this.image,
    required this.overlay,
    required this.signs,
    required this.selected,
    required this.enter,
    required this.spin,
    required this.draws,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    this.guideX = false,
    this.guideY = false,
    this.guideAngle = false,
    this.selectedMark,
    this.onHandleStart,
    this.onHandleUpdate,
    this.onHandleEnd,
    this.onDeleteMark,
  });

  final bool guideX, guideY, guideAngle;

  /// Tanlangan element (burchaklarida boshqaruv belgilari).
  final ScanMark? selectedMark;
  final void Function(Offset local, Size size, bool scales)? onHandleStart;
  final void Function(Offset local, Size size)? onHandleUpdate;
  final VoidCallback? onHandleEnd;
  final VoidCallback? onDeleteMark;

  final ReviewPage page;
  final ui.Image? image;
  final ScanOverlay overlay;
  final Map<String, ui.Image> signs;
  final int? selected;
  final Animation<double> enter;
  final Animation<double> spin;
  final bool draws;
  final void Function(ScaleStartDetails, Size) onStart;
  final void Function(ScaleUpdateDetails, Size) onUpdate;
  final VoidCallback onEnd;

  /// Tanlangan element burchaklari: chap tepa — o'chirish (qizil ×), o'ng tepa — burish, o'ng past —
  /// kattalashtirish va burish (sudrab), chap past — "boshqariladi" nuqtasi. Belgilar 28 pt, bosish joyi 44 pt.
  List<Widget> _handles(BuildContext context, ScanMark m, Size size) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final b = m.boundsOn(size.height / size.width);
    final r = Rect.fromLTRB(
      b.left * size.width,
      b.top * size.height,
      b.right * size.width,
      b.bottom * size.height,
    ).inflate(6);
    final placed = m is ScanPlacedMark;
    Widget at(Offset c, Widget child) =>
        Positioned(left: c.dx - 22, top: c.dy - 22, width: 44, height: 44, child: child);
    Widget knob(IconData icon, Color bg, Color fg) => Center(
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Icon(icon, size: 15, color: fg),
      ),
    );
    Widget drag(String tip, IconData icon, {required bool scales, required Key key}) => Tooltip(
      message: tip,
      // Xom barmoq hodisalari: dastak barmoqni darhol oladi (tik yoki yotiq sudrashni sahifa "o'g'irlamaydi").
      child: Listener(
        key: key,
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => onHandleStart?.call(_local(context, e.position), size, scales),
        onPointerMove: (e) => onHandleUpdate?.call(_local(context, e.position), size),
        onPointerUp: (_) => onHandleEnd?.call(),
        onPointerCancel: (_) => onHandleEnd?.call(),
        child: knob(icon, cs.primary, cs.onPrimary),
      ),
    );
    return [
      if (guideAngle) IgnorePointer(child: CustomPaint(painter: _AngleBoxPainter(r, cs.primary))),
      at(
        r.topLeft,
        Semantics(
          button: true,
          label: l.scannerEditorMarkDelete,
          child: GestureDetector(
            key: const ValueKey('scan-studio-mark-delete'),
            behavior: HitTestBehavior.opaque,
            onTap: onDeleteMark,
            child: knob(AppIcons.close, cs.error, Colors.white),
          ),
        ),
      ),
      if (placed) ...[
        at(
          r.topRight,
          drag(
            l.scannerEditorMarkRotate,
            AppIcons.arrowClockwise,
            scales: false,
            key: const ValueKey('scan-studio-mark-rotate'),
          ),
        ),
        at(
          r.bottomRight,
          drag(
            l.scannerEditorMarkResize,
            AppIcons.arrowsOut,
            scales: true,
            key: const ValueKey('scan-studio-mark-resize'),
          ),
        ),
      ],
      at(r.bottomLeft, IgnorePointer(child: knob(AppIcons.handPointing, Colors.white, cs.primary))),
    ];
  }

  /// Ekran nuqtasi → qog'oz ichidagi nuqta (sahna o'zgartirishlari hisobga olinadi).
  static Offset _local(BuildContext context, Offset global) {
    final box = context.findRenderObject();
    return box is RenderBox ? box.globalToLocal(global) : global;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final img = image;
    final adjust = overlay.adjust;
    final double aspect;
    Widget picture;
    if (img != null) {
      final odd = page.turns.isOdd;
      aspect = odd ? img.height / img.width : img.width / img.height;
      picture = RotatedBox(
        quarterTurns: page.turns,
        child: RawImage(image: img, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
      );
      if (adjust.hasTone) {
        picture = ColorFiltered(colorFilter: ColorFilter.matrix(adjust.toneMatrix()), child: picture);
      }
    } else {
      // Jonli ko'rinish hali tayyor emas — tayyor rasm (bir lahza).
      aspect = 0.72;
      picture = ScanPageImage(page: page.baseImage ?? page.source, turns: page.turns);
    }
    final paper = AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, c) {
          final size = Size(c.maxWidth, c.maxHeight);
          return GestureDetector(
            key: const ValueKey('scan-studio-canvas'),
            behavior: HitTestBehavior.opaque,
            onScaleStart: draws ? (d) => onStart(d, size) : null,
            onScaleUpdate: draws ? (d) => onUpdate(d, size) : null,
            onScaleEnd: draws ? (_) => onEnd() : null,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                if (img == null)
                  picture
                else
                  // Kelishda: ostida asl surat, skan chizig'i o'tgan joy — tiniq ko'rinish.
                  AnimatedBuilder(
                    animation: enter,
                    child: picture,
                    builder: (context, child) {
                      final f = _SweepPainter.reveal(enter.value);
                      if (f >= 1) return child!;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ScanPageImage(page: page.source, turns: page.turns),
                          ClipRect(clipper: _TopClipper(f), child: child),
                        ],
                      );
                    },
                  ),
                if (img != null)
                  CustomPaint(
                    painter: ScanOverlayPainter(
                      overlay: overlay,
                      signs: signs,
                      selected: selected,
                      selectColor: cs.primary,
                    ),
                  ),
                if (guideX || guideY)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _GuidePainter(x: guideX, y: guideY, color: cs.primary),
                    ),
                  ),
                if (selectedMark != null) ..._handles(context, selectedMark!, size),
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: enter,
                    builder: (_, _) => CustomPaint(painter: _SweepPainter(enter.value, cs.primary)),
                  ),
                ),
                // "Tiniqlashtirilmoqda" — chiziq yurganda.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 14,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: enter,
                      builder: (context, _) {
                        final t = enter.value;
                        final a = t <= 0.3 || t >= 1
                            ? 0.0
                            : (t < 0.4 ? (t - 0.3) / 0.1 : (t > 0.9 ? (1 - t) / 0.1 : 1.0));
                        if (a <= 0) return const SizedBox.shrink();
                        return Opacity(
                          opacity: a,
                          child: Center(child: _EnhancingChip()),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([enter, spin]),
        child: paper,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform((enter.value / 0.5).clamp(0.0, 1.0));
          final s = 1.22 - 0.22 * t;
          final lift = (1 - t) * 40;
          final turn = (1 - Curves.easeOutBack.transform(spin.value)) * -math.pi / 2;
          return Opacity(
            opacity: (0.25 + 0.75 * t).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, lift),
              child: Transform.rotate(
                angle: turn,
                child: Transform.scale(
                  scale: s,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06 + 0.16 * t),
                          blurRadius: 6 + 16 * t,
                          offset: Offset(0, 2 + 6 * t),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kelishdagi "skanerlash" bezagi: burchak belgilari yonadi va so'nadi, yuqoridan pastga ko'k nurli chiziq
/// o'tadi (ortida och ko'k iz). [t] — kelish animatsiyasi (0…1); 1 da hech narsa chizilmaydi.
class _SweepPainter extends CustomPainter {
  _SweepPainter(this.t, this.color);

  /// Chiziq o'tgan qism (0…1) — shu qadar tiniq ko'rinish ochilgan.
  static double reveal(double t) {
    if (t >= 0.95) return 1;
    final s = ((t - 0.4) / 0.55).clamp(0.0, 1.0);
    return Curves.easeInOutCubic.transform(s);
  }

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final w = size.width, h = size.height;
    // Burchaklar: 0,3…0,5 da paydo bo'ladi, 0,85…1 da so'nadi.
    final cornerIn = ((t - 0.3) / 0.2).clamp(0.0, 1.0);
    final cornerOut = 1 - ((t - 0.85) / 0.15).clamp(0.0, 1.0);
    final ca = cornerIn * cornerOut;
    if (ca > 0) {
      final len = math.min(w, h) * 0.12 * (0.6 + 0.4 * cornerIn);
      final p = Paint()
        ..color = color.withValues(alpha: ca)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      const inset = 2.0;
      for (final (x, y, sx, sy) in [
        (inset, inset, 1.0, 1.0),
        (w - inset, inset, -1.0, 1.0),
        (inset, h - inset, 1.0, -1.0),
        (w - inset, h - inset, -1.0, -1.0),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y + sy * len)
            ..lineTo(x, y)
            ..lineTo(x + sx * len, y),
          p,
        );
      }
    }
    // Chiziq: 0,4…0,95 oralig'ida yuqoridan pastga.
    final s = ((t - 0.4) / 0.55).clamp(0.0, 1.0);
    if (s <= 0 || s >= 1) return;
    final y = Curves.easeInOutCubic.transform(s) * h;
    final fade = math.sin(s * math.pi).clamp(0.0, 1.0);
    final trail = h * 0.18;
    canvas.drawRect(
      Rect.fromLTRB(0, math.max(0, y - trail), w, y),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, y - trail), Offset(0, y), [
          color.withValues(alpha: 0),
          color.withValues(alpha: 0.18 * fade),
        ]),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, y - 6, w, y + 6),
      Paint()
        ..color = color.withValues(alpha: 0.35 * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawLine(
      Offset(0, y),
      Offset(w, y),
      Paint()
        ..color = Color.lerp(color, Colors.white, 0.35)!.withValues(alpha: fade)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.t != t || old.color != color;
}

/// Sahifa hali kelmagan: oq "qog'oz", ustidan yaltirash o'tib turadi.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.wait, required this.label});

  final Animation<double> wait;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 180,
              child: AspectRatio(
                aspectRatio: 0.72,
                child: AnimatedBuilder(
                  animation: wait,
                  builder: (_, _) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: CustomPaint(painter: _SweepPainter(0.4 + 0.55 * wait.value, cs.primary)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(label, style: theme.textTheme.titleSmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.tooltip, required this.icon, required this.onPressed});

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: onPressed == null ? 0.35 : 1,
      duration: motionDurationOf(context, const Duration(milliseconds: 160)),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: cs.surface.withValues(alpha: 0.9),
          minimumSize: const Size(48, 48),
        ),
        icon: Icon(icon, size: 20, color: cs.onSurface),
      ),
    );
  }
}

/// Pastki panel: tanlangan asbob sozlamalari (filtr eskizlari, rang va qalinlik, sozlash slayderlari,
/// tanlangan belgini o'chirish) va bitta qatordagi hamma asbob. Birinchi marta pastdan ko'tariladi,
/// asboblar chapdan navbat bilan chiqadi.
class _StudioPanel extends StatelessWidget {
  const _StudioPanel({
    required this.anim,
    required this.tool,
    required this.page,
    required this.st,
    required this.ink,
    required this.width,
    required this.selected,
    required this.live,
    required this.ocr,
    required this.canAdd,
    required this.onTool,
    required this.onFilter,
    required this.onFilterAll,
    required this.onInk,
    required this.onWidth,
    required this.onAdjust,
    required this.onAdjustEnd,
    required this.onDeleteMark,
  });

  final Animation<double> anim;
  final StudioTool tool;
  final ReviewPage page;
  final ScanReviewState st;
  final int ink;
  final double width;
  final ScanMark? selected;
  final ScanLivePreview? live;
  final bool ocr;
  final bool canAdd;
  final ValueChanged<StudioTool> onTool;
  final ValueChanged<ScanFilter> onFilter;
  final ValueChanged<ScanFilter> onFilterAll;
  final ValueChanged<int> onInk;
  final ValueChanged<double> onWidth;
  final ValueChanged<ScanAdjust> onAdjust;
  final VoidCallback onAdjustEnd;
  final VoidCallback? onDeleteMark;

  static Widget glyphOf(StudioTool t, Color color) => switch (t) {
    StudioTool.filter => ScanGlyphIcon(ScanGlyph.filter, color: color, size: 24),
    StudioTool.ocr => ScanGlyphIcon(ScanGlyph.text, color: color, size: 24),
    _ => Icon(
      switch (t) {
        StudioTool.crop => AppIcons.crop,
        StudioTool.rotate => AppIcons.rotateRight,
        StudioTool.pen => AppIcons.pen,
        StudioTool.marker => AppIcons.highlighter,
        StudioTool.erase => AppIcons.eraser,
        StudioTool.rect => AppIcons.square,
        StudioTool.arrow => AppIcons.arrowUpRight,
        StudioTool.text => AppIcons.textT,
        StudioTool.sign => AppIcons.signature,
        StudioTool.watermark => AppIcons.drop,
        StudioTool.adjust => AppIcons.sliders,
        StudioTool.select => AppIcons.handPointing,
        StudioTool.add => AppIcons.add,
        StudioTool.delete => AppIcons.delete,
        _ => AppIcons.edit,
      },
      size: 24,
      color: color,
    ),
  };

  static String labelOf(AppLocalizations l, StudioTool t) => switch (t) {
    StudioTool.filter => l.scannerToolFilter,
    StudioTool.crop => l.scannerToolCrop,
    StudioTool.rotate => l.scannerPageRotate,
    StudioTool.pen => l.scannerEditorPen,
    StudioTool.marker => l.scannerEditorMarker,
    StudioTool.erase => l.scannerEditorErase,
    StudioTool.rect => l.scannerEditorRect,
    StudioTool.arrow => l.scannerEditorArrow,
    StudioTool.text => l.scannerEditorText,
    StudioTool.sign => l.scannerEditorSign,
    StudioTool.watermark => l.scannerEditorWatermark,
    StudioTool.adjust => l.scannerEditorAdjust,
    StudioTool.select => l.scannerEditorSelect,
    StudioTool.ocr => l.scannerEditorStudioOcr,
    StudioTool.add => l.scannerAddPage,
    StudioTool.delete => l.scannerPageDelete,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final panel = theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface;
    final tools = [
      for (final t in StudioTool.values)
        if ((t != StudioTool.ocr || ocr) && (t != StudioTool.add || canAdd)) t,
    ];
    final options = _options(context, l);
    return SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
        CurvedAnimation(
          parent: anim,
          curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
        ),
      ),
      child: DecoratedBox(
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
              MotionSize(
                duration: const Duration(milliseconds: 240),
                child: AnimatedSwitcher(
                  duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                  child: KeyedSubtree(key: ValueKey(tool), child: options),
                ),
              ),
              SizedBox(
                height: 80,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0, 0.9, 1],
                  ).createShader(r),
                  child: ListView(
                    key: const ValueKey('scan-studio-tools'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(8, 6, 28, 6),
                    children: [
                      for (var i = 0; i < tools.length; i++)
                        _Staggered(
                          anim: anim,
                          index: i,
                          child: _ToolButton(
                            key: ValueKey('scan-studio-tool-${tools[i].name}'),
                            glyph: (c) => glyphOf(tools[i], c),
                            label: labelOf(l, tools[i]),
                            selected: tools[i] == tool,
                            destructive: tools[i] == StudioTool.delete,
                            onTap: () => onTool(tools[i]),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _options(BuildContext context, AppLocalizations l) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final colorable = selected is ScanTextMark || selected is ScanSignMark;
    switch (tool) {
      case StudioTool.filter:
        final allSame = st.pages.every((p) => p.edit.filter == page.edit.filter);
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: ScanFilterStrip(
            value: page.edit.filter,
            page: page.source,
            thumbOf: (f) => live?.thumb(page.key, f),
            onChanged: onFilter,
            showApplyAll: st.pages.length > 1,
            onApplyAll: allSame ? null : () => onFilterAll(page.edit.filter),
          ),
        );
      case StudioTool.adjust:
        final a = page.edit.overlay.adjust;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Slider(
                label: l.scannerEditorBrightness,
                value: a.brightness,
                onChanged: (v) => onAdjust(a.copyWith(brightness: v)),
                onEnd: onAdjustEnd,
              ),
              _Slider(
                label: l.scannerEditorContrast,
                value: a.contrast,
                onChanged: (v) => onAdjust(a.copyWith(contrast: v)),
                onEnd: onAdjustEnd,
              ),
              _Slider(
                label: l.scannerEditorSharpness,
                value: a.detail,
                min: 0,
                onChanged: (v) => onAdjust(a.copyWith(detail: v)),
                onEnd: onAdjustEnd,
              ),
            ],
          ),
        );
      case StudioTool.pen || StudioTool.marker || StudioTool.erase || StudioTool.rect || StudioTool.arrow:
        final palette = tool == StudioTool.marker
            ? const [ScanInks.yellow, ScanInks.blue, ScanInks.red]
            : ScanInks.annotate;
        final widths = tool == StudioTool.marker || tool == StudioTool.erase
            ? const [0.02, 0.03, 0.05]
            : const [0.004, 0.006, 0.01];
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Row(
            children: [
              if (tool != StudioTool.erase)
                for (final c in palette) _Swatch(color: Color(c), selected: c == ink, onTap: () => onInk(c)),
              const Spacer(),
              for (final w in widths) _Thickness(value: w, selected: (w - width).abs() < 1e-6, onTap: () => onWidth(w)),
            ],
          ),
        );
      case StudioTool.select || StudioTool.text || StudioTool.sign || StudioTool.watermark:
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              if (colorable)
                for (final c in ScanInks.annotate.where((c) => c != ScanInks.yellow))
                  _Swatch(color: Color(c), selected: c == ink, onTap: () => onInk(c))
              else
                Expanded(
                  child: Text(
                    onDeleteMark == null ? l.scannerEditorSelectHint : l.scannerEditorSelectedHint,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                  ),
                ),
              if (colorable) const Spacer(),
              if (onDeleteMark != null)
                IconButton(
                  tooltip: l.scannerPageDelete,
                  onPressed: onDeleteMark,
                  icon: Icon(AppIcons.delete, color: cs.error),
                ),
            ],
          ),
        );
      default:
        return const SizedBox(width: double.infinity);
    }
  }
}

/// Asbob chapdan navbat bilan chiqadi (panel ko'tarilishi bilan).
class _Staggered extends StatelessWidget {
  const _Staggered({required this.anim, required this.index, required this.child});

  final Animation<double> anim;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = math.min(0.25 + index * 0.05, 0.8);
    final a = CurvedAnimation(
      parent: anim,
      curve: Interval(start, math.min(start + 0.3, 1), curve: Curves.easeOutBack),
    );
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (_, child) => Opacity(
        opacity: a.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - a.value) * 18), child: child),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.selected,
    required this.destructive,
    required this.onTap,
  });

  final Widget Function(Color color) glyph;
  final String label;
  final bool selected;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = destructive ? cs.error : (selected ? cs.primary : cs.onSurface);
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: motionDurationOf(context, const Duration(milliseconds: 180)),
          width: 74,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? cs.primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.12 : 1,
                duration: motionDurationOf(context, const Duration(milliseconds: 180)),
                curve: Curves.easeOutBack,
                child: glyph(color),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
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
    final d = (value * 700).clamp(6.0, 22.0);
    return InkResponse(
      onTap: onTap,
      radius: 24,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: d,
            height: d,
            decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? cs.primary : cs.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.onEnd,
    this.min = -1,
  });

  final double min;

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
            value: value.clamp(min, 1.0),
            min: min,
            max: 1,
            onChanged: onChanged,
            onChangeEnd: (_) => onEnd(),
          ),
        ),
      ],
    );
  }
}

/// Tekislash chiziqlari: sahifa o'rtasidan tik ([x]) va yotiq ([y]) uzuq ko'k chiziq.
class _GuidePainter extends CustomPainter {
  _GuidePainter({required this.x, required this.y, required this.color});

  final bool x, y;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    void dashed(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      for (var t = 0.0; t < len; t += 10) {
        canvas.drawLine(a + dir * t, a + dir * math.min(t + 6, len), p);
      }
    }

    if (x) dashed(Offset(size.width / 2, 0), Offset(size.width / 2, size.height));
    if (y) dashed(Offset(0, size.height / 2), Offset(size.width, size.height / 2));
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.x != x || old.y != y || old.color != color;
}

/// Burilish 0°/90° ga yopishganda tanlov ramkasi qalinroq chiziladi.
class _AngleBoxPainter extends CustomPainter {
  _AngleBoxPainter(this.rect, this.color);

  final Rect rect;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_AngleBoxPainter old) => old.rect != rect || old.color != color;
}

/// Sahifalar qatori: har sahifa eskizi va raqami; joriysi ko'k ramkada va "⋮" bilan — o'sha sahifaning o'z
/// menyusi (kesish, burish, filtr, tahrir, matn, tozalash, o'chirish). Boshqasini bosish — o'shanga o'tish,
/// bosib turish — o'sha sahifa menyusi.
class _PageStrip extends StatelessWidget {
  const _PageStrip({
    required this.pages,
    required this.current,
    required this.menuLabel,
    required this.onTap,
    required this.onMenu,
  });

  final List<ReviewPage> pages;
  final int current;
  final String menuLabel;
  final ValueChanged<ReviewPage> onTap;
  final ValueChanged<ReviewPage> onMenu;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: false,
        itemCount: pages.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final p = pages[i];
          final on = p.key == current;
          return Semantics(
            button: true,
            selected: on,
            label: '${i + 1}',
            hint: on ? menuLabel : null,
            child: GestureDetector(
              key: ValueKey('scan-studio-page-${p.key}'),
              onTap: () => on ? onMenu(p) : onTap(p),
              onLongPress: () => onMenu(p),
              child: AnimatedContainer(
                duration: motionDurationOf(context, const Duration(milliseconds: 180)),
                width: on ? 62 : 40,
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: on ? cs.primary : cs.outlineVariant, width: on ? 2 : 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ScanPageImage(page: p.image, turns: p.turns),
                          Positioned(
                            left: 2,
                            bottom: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: on ? cs.primary : Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (on) Expanded(child: Icon(AppIcons.moreVertical, size: 18, color: cs.primary)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Yuqoridan [f] ulushini qoldiradi (tiniq ko'rinishning ochilgan qismi).
class _TopClipper extends CustomClipper<Rect> {
  _TopClipper(this.f);

  final double f;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width, size.height * f);

  @override
  bool shouldReclip(_TopClipper old) => old.f != f;
}

class _EnhancingChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.sparkle, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              l.scannerEditorEnhancing,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
