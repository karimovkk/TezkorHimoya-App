import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import 'image_edit.dart';

/// Rasmni yuborishdan oldin tahrirlash (2026-11-26, egasi: "qulay, sodda, animatsiyalari bilan
/// silliq"): qora fon, tepada × · ↶ ↷ · "Tayyor", o'rtada rasm, pastda 4 asbob — Kesish, Burish,
/// Chizish (ko'k, qizil, oq), Yashirish (pasport, karta raqami, yuz — to'liq bo'yaladi). Asl fayl
/// o'zgarmaydi: natija — yangi JPEG ([exportEdit]); o'zgarish bo'lmasa — null.
Future<File?> openImageEditor(BuildContext context, String path) =>
    Navigator.of(context, rootNavigator: true).push<File>(
      PageRouteBuilder<File>(
        transitionDuration: motionDurationOf(context, const Duration(milliseconds: 280)),
        reverseTransitionDuration: motionDurationOf(context, const Duration(milliseconds: 220)),
        pageBuilder: (_, _, _) => ImageEditorScreen(path: path),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(a), child: child),
        ),
      ),
    );

class ImageEditorScreen extends StatefulWidget {
  const ImageEditorScreen({super.key, required this.path, this.image});

  final String path;

  /// Testlar uchun tayyor rasm (berilsa fayl o'qilmaydi).
  final ui.Image? image;

  static const drawColors = [AppColors.brandBlue, Color(0xFFE5332A), Colors.white];

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  ui.Image? _image;
  bool _failed = false;
  bool _saving = false;
  ImageEditTool? _tool;
  Color _color = ImageEditorScreen.drawColors.first;

  final _history = <ImageEditState>[const ImageEditState()];
  int _at = 0;
  ImageEditState get _s => _history[_at];

  /// Chizilayotgan chiziq (barmoq hali ko'tarilmagan).
  EditStroke? _live;

  /// Kesish rejimida tahrirlanayotgan to'rtburchak (burilgan rasmda, 0…1).
  Rect? _cropDraft;

  @override
  void initState() {
    super.initState();
    final given = widget.image;
    if (given != null) {
      _image = given;
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    try {
      final image = await loadEditImage(widget.path);
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _image = image);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    if (widget.image == null) _image?.dispose();
    super.dispose();
  }

  void _push(ImageEditState next) {
    if (next == _s) return;
    setState(() {
      _history
        ..removeRange(_at + 1, _history.length)
        ..add(next);
      _at = _history.length - 1;
    });
  }

  void _undo() {
    if (_at == 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _at--;
      _cropDraft = null;
    });
  }

  void _redo() {
    if (_at >= _history.length - 1) return;
    HapticFeedback.selectionClick();
    setState(() => _at++);
  }

  void _pick(ImageEditTool tool) {
    HapticFeedback.selectionClick();
    setState(() {
      _commitCrop();
      if (_tool == tool) {
        _tool = null;
      } else {
        _tool = tool;
        if (tool == ImageEditTool.crop) _cropDraft = _s.crop;
      }
    });
  }

  void _rotate() {
    HapticFeedback.selectionClick();
    _commitCrop();
    _push(_s.rotated());
    if (_tool == ImageEditTool.crop) _cropDraft = _s.crop;
  }

  void _commitCrop() {
    final d = _cropDraft;
    if (d == null) return;
    _cropDraft = null;
    if (d != _s.crop) {
      _history
        ..removeRange(_at + 1, _history.length)
        ..add(_s.copyWith(crop: d));
      _at = _history.length - 1;
    }
  }

  Future<void> _done() async {
    final image = _image;
    if (image == null || _saving) return;
    setState(_commitCrop);
    if (_s.untouched) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = true);
    try {
      final file = await exportEdit(image, _s);
      if (mounted) Navigator.of(context).pop(file);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).commonImageEditFailed)));
    }
  }

  // ── Chizish ────────────────────────────────────────────────────────

  Offset? _toSource(Offset local, Size view) {
    final image = _image;
    if (image == null) return null;
    final m = viewMatrix(Size(image.width.toDouble(), image.height.toDouble()), _s, view);
    final inv = Matrix4.tryInvert(m);
    if (inv == null) return null;
    return MatrixUtils.transformPoint(inv, local);
  }

  double _strokeWidth(Size view, {required bool redact}) {
    final image = _image!;
    final m = viewMatrix(Size(image.width.toDouble(), image.height.toDouble()), _s, view);
    final scale = m.getMaxScaleOnAxis();
    // Ekranda: chizish 6 pt, yashirish 28 pt — asl pikselga o'giriladi.
    return (redact ? 28 : 6) / scale;
  }

  void _strokeStart(Offset local, Size view) {
    final tool = _tool;
    if (tool != ImageEditTool.draw && tool != ImageEditTool.redact) return;
    final p = _toSource(local, view);
    if (p == null) return;
    final redact = tool == ImageEditTool.redact;
    setState(() {
      _live = EditStroke(
        points: [p],
        color: redact ? AppColors.brandInk : _color,
        width: _strokeWidth(view, redact: redact),
        redact: redact,
      );
    });
  }

  void _strokeMove(Offset local, Size view) {
    final live = _live;
    final p = _toSource(local, view);
    if (live == null || p == null) return;
    setState(() => _live = live.extend(p));
  }

  void _strokeEnd() {
    final live = _live;
    if (live == null) return;
    _live = null;
    _push(_s.copyWith(strokes: [..._s.strokes, live]));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final image = _image;
    final motion = motionDurationOf(context, const Duration(milliseconds: 220));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(
                canUndo: _at > 0,
                canRedo: _at < _history.length - 1,
                saving: _saving,
                onClose: () => Navigator.of(context).pop(),
                onUndo: _undo,
                onRedo: _redo,
                onDone: image == null ? null : _done,
              ),
              Expanded(
                child: _failed
                    ? Center(
                        child: Text(l.commonImageEditFailed, style: const TextStyle(color: Colors.white70)),
                      )
                    : image == null
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final view = box.biggest;
                            final cropping = _tool == ImageEditTool.crop;
                            return AnimatedSwitcher(
                              duration: motion,
                              child: KeyedSubtree(
                                key: ValueKey('${_s.turns}-$cropping'),
                                child: cropping
                                    ? _CropView(
                                        image: image,
                                        state: _s,
                                        draft: _cropDraft ?? _s.crop,
                                        view: view,
                                        onChanged: (r) => setState(() => _cropDraft = r),
                                      )
                                    : GestureDetector(
                                        onPanStart: (d) => _strokeStart(d.localPosition, view),
                                        onPanUpdate: (d) => _strokeMove(d.localPosition, view),
                                        onPanEnd: (_) => _strokeEnd(),
                                        child: CustomPaint(
                                          size: view,
                                          painter: _EditPainter(image: image, state: _s, live: _live, cropped: true),
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
              // Rang tanlash (faqat chizishda).
              AnimatedSwitcher(
                duration: motion,
                transitionBuilder: (child, a) => SizeTransition(
                  sizeFactor: a,
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: _tool == ImageEditTool.draw
                    ? _ColorRow(
                        key: const ValueKey('colors'),
                        selected: _color,
                        onPick: (c) => setState(() => _color = c),
                      )
                    : const SizedBox(key: ValueKey('none'), width: double.infinity),
              ),
              _ToolBar(tool: _tool, onPick: _pick, onRotate: image == null ? null : _rotate),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditPainter extends CustomPainter {
  _EditPainter({required this.image, required this.state, required this.live, required this.cropped});

  final ui.Image image;
  final ImageEditState state;
  final EditStroke? live;
  final bool cropped;

  @override
  void paint(Canvas canvas, Size size) {
    final m = viewMatrix(Size(image.width.toDouble(), image.height.toDouble()), state, size, cropped: cropped);
    canvas.save();
    canvas.clipRect(MatrixUtils.transformRect(m, _visible()));
    canvas.transform(m.storage);
    paintEdit(canvas, image, [...state.strokes, ?live]);
    canvas.restore();
  }

  /// Asl pikseldagi ko'rinadigan qism (kesish) — ekranda kesib ko'rsatish uchun.
  Rect _visible() {
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final rs = rotatedSize(source, state.turns);
    final c = cropped ? state.crop : const Rect.fromLTRB(0, 0, 1, 1);
    final rect = Rect.fromLTRB(c.left * rs.width, c.top * rs.height, c.right * rs.width, c.bottom * rs.height);
    final inv = Matrix4.tryInvert(rotationMatrix(source, state.turns)) ?? Matrix4.identity();
    return MatrixUtils.transformRect(inv, rect);
  }

  @override
  bool shouldRepaint(_EditPainter old) =>
      old.image != image || old.state != state || old.live != live || old.cropped != cropped;
}

/// Kesish: butun burilgan rasm, ustida ramka (4 burchak va chetlar suriladi, ichi — ko'chiriladi),
/// tashqarisi xira, ichida 3 × 3 to'r.
class _CropView extends StatefulWidget {
  const _CropView({
    required this.image,
    required this.state,
    required this.draft,
    required this.view,
    required this.onChanged,
  });

  final ui.Image image;
  final ImageEditState state;
  final Rect draft;
  final Size view;
  final ValueChanged<Rect> onChanged;

  @override
  State<_CropView> createState() => _CropViewState();
}

class _CropViewState extends State<_CropView> {
  /// Qaysi qism ushlangan: 0..3 — burchaklar (chap-tepa, o'ng-tepa, o'ng-past, chap-past), 4 — ichi.
  int? _grip;

  /// Burilgan rasmning ekrandagi joyi.
  Rect get _frame {
    final source = Size(widget.image.width.toDouble(), widget.image.height.toDouble());
    final rs = rotatedSize(source, widget.state.turns);
    final scale = math.min(widget.view.width / rs.width, widget.view.height / rs.height);
    final w = rs.width * scale;
    final h = rs.height * scale;
    return Rect.fromLTWH((widget.view.width - w) / 2, (widget.view.height - h) / 2, w, h);
  }

  Rect get _onScreen {
    final f = _frame;
    final d = widget.draft;
    return Rect.fromLTRB(
      f.left + d.left * f.width,
      f.top + d.top * f.height,
      f.left + d.right * f.width,
      f.top + d.bottom * f.height,
    );
  }

  void _start(Offset p) {
    final r = _onScreen;
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    for (var i = 0; i < 4; i++) {
      if ((corners[i] - p).distance < 36) {
        _grip = i;
        return;
      }
    }
    _grip = r.contains(p) ? 4 : null;
  }

  void _move(Offset delta) {
    final g = _grip;
    if (g == null) return;
    final f = _frame;
    final dx = delta.dx / f.width;
    final dy = delta.dy / f.height;
    var d = widget.draft;
    const min = 0.08;
    switch (g) {
      case 0:
        d = Rect.fromLTRB(
          (d.left + dx).clamp(0, d.right - min),
          (d.top + dy).clamp(0, d.bottom - min),
          d.right,
          d.bottom,
        );
      case 1:
        d = Rect.fromLTRB(
          d.left,
          (d.top + dy).clamp(0, d.bottom - min),
          (d.right + dx).clamp(d.left + min, 1),
          d.bottom,
        );
      case 2:
        d = Rect.fromLTRB(d.left, d.top, (d.right + dx).clamp(d.left + min, 1), (d.bottom + dy).clamp(d.top + min, 1));
      case 3:
        d = Rect.fromLTRB((d.left + dx).clamp(0, d.right - min), d.top, d.right, (d.bottom + dy).clamp(d.top + min, 1));
      default:
        final mx = dx.clamp(-d.left, 1 - d.right);
        final my = dy.clamp(-d.top, 1 - d.bottom);
        d = d.shift(Offset(mx, my));
    }
    widget.onChanged(d);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) => _start(d.localPosition),
      onPanUpdate: (d) => _move(d.delta),
      onPanEnd: (_) => _grip = null,
      child: CustomPaint(
        size: widget.view,
        painter: _EditPainter(image: widget.image, state: widget.state, live: null, cropped: false),
        foregroundPainter: _CropOverlayPainter(rect: _onScreen, frame: _frame),
      ),
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  _CropOverlayPainter({required this.rect, required this.frame});

  final Rect rect;
  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(frame)
      ..addRect(rect);
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.55));
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(rect, line);
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;
    for (var i = 1; i < 3; i++) {
      final x = rect.left + rect.width * i / 3;
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
    }
    final handle = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const len = 18.0;
    for (final (c, sx, sy) in [
      (rect.topLeft, 1.0, 1.0),
      (rect.topRight, -1.0, 1.0),
      (rect.bottomRight, -1.0, -1.0),
      (rect.bottomLeft, 1.0, -1.0),
    ]) {
      canvas.drawLine(c, c + Offset(len * sx, 0), handle);
      canvas.drawLine(c, c + Offset(0, len * sy), handle);
    }
  }

  @override
  bool shouldRepaint(_CropOverlayPainter old) => old.rect != rect || old.frame != frame;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.canUndo,
    required this.canRedo,
    required this.saving,
    required this.onClose,
    required this.onUndo,
    required this.onRedo,
    required this.onDone,
  });

  final bool canUndo;
  final bool canRedo;
  final bool saving;
  final VoidCallback onClose;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const white = Colors.white;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('image-edit-close'),
            tooltip: l.commonClose,
            onPressed: onClose,
            icon: const Icon(AppIcons.close, color: white),
          ),
          const Spacer(),
          IconButton(
            key: const ValueKey('image-edit-undo'),
            tooltip: l.commonImageEditUndo,
            onPressed: canUndo ? onUndo : null,
            icon: Icon(AppIcons.undo, color: canUndo ? white : Colors.white30),
          ),
          IconButton(
            key: const ValueKey('image-edit-redo'),
            tooltip: l.commonImageEditRedo,
            onPressed: canRedo ? onRedo : null,
            icon: Icon(AppIcons.redo, color: canRedo ? white : Colors.white30),
          ),
          const Spacer(),
          FilledButton(
            key: const ValueKey('image-edit-done'),
            onPressed: saving ? null : onDone,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size(88, 40),
              shape: const StadiumBorder(),
            ),
            child: saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(l.commonImageEditDone),
          ),
        ],
      ),
    );
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({super.key, required this.selected, required this.onPick});

  final Color selected;
  final ValueChanged<Color> onPick;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final c in ImageEditorScreen.drawColors)
            GestureDetector(
              onTap: () => onPick(c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: c == selected ? 34 : 28,
                height: c == selected ? 34 : 28,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: c == selected ? 3 : 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ToolBar extends StatelessWidget {
  const _ToolBar({required this.tool, required this.onPick, required this.onRotate});

  final ImageEditTool? tool;
  final ValueChanged<ImageEditTool> onPick;
  final VoidCallback? onRotate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget item(String key, IconData icon, String label, bool on, VoidCallback? tap) => Expanded(
      child: Semantics(
        button: true,
        selected: on,
        child: InkWell(
          key: ValueKey('image-edit-$key'),
          onTap: tap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: on ? AppColors.brandBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Row(
        children: [
          item('crop', AppIcons.crop, l.commonImageEditCrop, tool == ImageEditTool.crop, () => onPick(ImageEditTool.crop)),
          item('rotate', AppIcons.redo, l.commonImageEditRotate, false, onRotate),
          item(
            'draw',
            AppIcons.scribble,
            l.commonImageEditDraw,
            tool == ImageEditTool.draw,
            () => onPick(ImageEditTool.draw),
          ),
          item(
            'redact',
            AppIcons.paintBrush,
            l.commonImageEditRedact,
            tool == ImageEditTool.redact,
            () => onPick(ImageEditTool.redact),
          ),
        ],
      ),
    );
  }
}
