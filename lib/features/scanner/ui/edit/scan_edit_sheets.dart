import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';

/// Oyna yopilish harakati tugagach (maydon hali chizilib turadi).
void _disposeLater(TextEditingController c) =>
    Future<void>.delayed(SheetFrame.closeDuration + const Duration(milliseconds: 200), c.dispose);

/// Oyna sarlavhasi: belgi va nom (o'rtada).
class _SheetHead extends StatelessWidget {
  const _SheetHead({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, size: 36, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontFamily: AppText.display, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// Matn qo'shish: yozish maydoni va "Qo'shish".
Future<String?> showScanTextSheet(BuildContext context) {
  final c = TextEditingController();
  return showActionSheet<String>(
    context,
    builder: (sheet) {
      final l = AppLocalizations.of(sheet);
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + MediaQuery.viewInsetsOf(sheet).bottom),
        child: StatefulBuilder(
          builder: (context, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHead(icon: AppIcons.textT, title: l.scannerEditorTextTitle),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('scan-edit-text-field'),
                controller: c,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                maxLength: 200,
                onChanged: (_) => set(() {}),
                decoration: InputDecoration(hintText: l.scannerEditorTextHint),
              ),
              const SizedBox(height: 8),
              WideButton(
                key: const ValueKey('scan-edit-text-add'),
                label: l.scannerEditorAdd,
                icon: AppIcons.check,
                onPressed: c.text.trim().isEmpty ? null : () => Navigator.of(sheet).pop(c.text.trim()),
              ),
            ],
          ),
        ),
      );
    },
  ).whenComplete(() => _disposeLater(c));
}

/// Chizilgan imzo: vaqtinchalik shaffof PNG va nisbati (bo'yi / eni).
typedef DrawnSignature = ({String path, double aspect});

/// Imzo chizish: oq maydon, siyoh ranglari, "Tozalash" va "Qo'yish". Imzo faqat telefonda.
Future<DrawnSignature?> showScanSignatureSheet(BuildContext context) =>
    showActionSheet<DrawnSignature>(context, enableDrag: false, builder: (sheet) => const _SignaturePad());

class _SignaturePad extends StatefulWidget {
  const _SignaturePad();

  @override
  State<_SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<_SignaturePad> {
  final _strokes = <List<Offset>>[];
  int _ink = ScanInks.signature.first;
  bool _busy = false;
  Size _size = Size.zero;

  static const _thick = 3.2;

  Future<void> _place() async {
    if (_strokes.isEmpty || _busy) return;
    setState(() => _busy = true);
    // Chizilgan joy chegarasi (bo'sh chetlar kesiladi), 3× aniqlikda.
    var l = double.infinity, t = double.infinity, r = -double.infinity, b = -double.infinity;
    for (final s in _strokes) {
      for (final p in s) {
        l = math.min(l, p.dx);
        t = math.min(t, p.dy);
        r = math.max(r, p.dx);
        b = math.max(b, p.dy);
      }
    }
    const pad = 8.0, k = 3.0;
    final rect = Rect.fromLTRB(l - pad, t - pad, r + pad, b + pad);
    final w = math.max(1, (rect.width * k).round()), h = math.max(1, (rect.height * k).round());
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)
      ..scale(k)
      ..translate(-rect.left, -rect.top);
    final paint = Paint()
      ..color = Color(_ink)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _thick
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in _strokes) {
      canvas.drawPath(_path(s), paint);
    }
    final image = await rec.endRecording().toImage(w, h);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null || !mounted) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/sign_${DateTime.now().microsecondsSinceEpoch}.png');
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    if (!mounted) return;
    Navigator.of(context).pop((path: file.path, aspect: h / w));
  }

  static Path _path(List<Offset> s) {
    final path = Path();
    if (s.isEmpty) return path;
    path.moveTo(s.first.dx, s.first.dy);
    if (s.length == 1) {
      path.lineTo(s.first.dx + 0.1, s.first.dy);
      return path;
    }
    for (var i = 1; i < s.length - 1; i++) {
      final mid = Offset((s[i].dx + s[i + 1].dx) / 2, (s[i].dy + s[i + 1].dy) / 2);
      path.quadraticBezierTo(s[i].dx, s[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(s.last.dx, s.last.dy);
    return path;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHead(icon: AppIcons.signature, title: l.scannerEditorSignTitle),
          const SizedBox(height: 4),
          Text(
            l.scannerEditorSignLead,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: cs.outlineVariant),
                borderRadius: BorderRadius.circular(16),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  _size = Size(c.maxWidth, c.maxHeight);
                  return GestureDetector(
                    key: const ValueKey('scan-sign-pad'),
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
                    onPanUpdate: (d) {
                      final p = d.localPosition;
                      if (p.dx < 0 || p.dy < 0 || p.dx > _size.width || p.dy > _size.height) return;
                      setState(() => _strokes.last.add(p));
                    },
                    child: CustomPaint(
                      painter: _PadPainter(_strokes, Color(_ink), _thick, l.scannerEditorSignHere, cs.outlineVariant),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final c in ScanInks.signature)
                InkResponse(
                  onTap: () => setState(() => _ink = c),
                  radius: 24,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Center(
                      child: Container(
                        width: c == _ink ? 28 : 22,
                        height: c == _ink ? 28 : 22,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: c == _ink ? cs.primary : cs.outlineVariant,
                            width: c == _ink ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: _strokes.isEmpty ? null : () => setState(_strokes.clear),
                icon: const Icon(AppIcons.eraser, size: 18),
                label: Text(l.scannerEditorClear),
              ),
            ],
          ),
          const SizedBox(height: 8),
          WideButton(
            key: const ValueKey('scan-sign-place'),
            label: l.scannerEditorPlace,
            icon: AppIcons.check,
            busy: _busy,
            onPressed: _strokes.isEmpty ? null : _place,
          ),
        ],
      ),
    );
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter(this.strokes, this.color, this.thick, this.hint, this.line);

  final List<List<Offset>> strokes;
  final Color color;
  final double thick;
  final String hint;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    // Imzo chizig'i va "shu yerga" yozuvi.
    final y = size.height * 0.72;
    canvas.drawLine(
      Offset(24, y),
      Offset(size.width - 24, y),
      Paint()
        ..color = line
        ..strokeWidth = 1,
    );
    if (strokes.isEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: hint,
          style: TextStyle(color: line, fontSize: 15),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 48);
      tp.paint(canvas, Offset((size.width - tp.width) / 2, y - tp.height - 10));
      tp.dispose();
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = thick
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in strokes) {
      canvas.drawPath(_SignaturePadState._path(s), paint);
    }
  }

  @override
  bool shouldRepaint(_PadPainter old) => true;
}

/// Suv belgisi: matn, shaffoflik, butun varaq bo'ylab yoki bitta; "Olib tashlash" (bo'sh matn).
Future<ScanWatermark?> showScanWatermarkSheet(BuildContext context, {ScanWatermark? current}) {
  final c = TextEditingController(text: current?.text ?? '');
  var tiled = current?.tiled ?? true;
  var opacity = current?.opacity ?? 0.25;
  var argb = current?.argb ?? ScanInks.gray;
  return showActionSheet<ScanWatermark>(
    context,
    builder: (sheet) {
      final l = AppLocalizations.of(sheet);
      final theme = Theme.of(sheet);
      final cs = theme.colorScheme;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + MediaQuery.viewInsetsOf(sheet).bottom),
        child: StatefulBuilder(
          builder: (context, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHead(icon: AppIcons.drop, title: l.scannerEditorWatermark),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('scan-wm-text'),
                controller: c,
                maxLength: 60,
                onChanged: (_) => set(() {}),
                decoration: InputDecoration(hintText: l.scannerEditorWatermarkHint),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.scannerEditorWatermarkTiled),
                trailing: AppSwitch(value: tiled, onChanged: (v) => set(() => tiled = v)),
                onTap: () => set(() => tiled = !tiled),
              ),
              Row(
                children: [
                  Text(l.scannerEditorOpacity, style: theme.textTheme.labelLarge),
                  Expanded(
                    child: Slider(value: opacity, min: 0.08, max: 0.6, onChanged: (v) => set(() => opacity = v)),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final col in ScanInks.watermark)
                    InkResponse(
                      onTap: () => set(() => argb = col),
                      radius: 24,
                      child: SizedBox.square(
                        dimension: 44,
                        child: Center(
                          child: Container(
                            width: col == argb ? 28 : 22,
                            height: col == argb ? 28 : 22,
                            decoration: BoxDecoration(
                              color: Color(col),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: col == argb ? cs.primary : cs.outlineVariant,
                                width: col == argb ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              WideButton(
                key: const ValueKey('scan-wm-apply'),
                label: c.text.trim().isEmpty && current != null ? l.scannerEditorRemove : l.scannerEditorAdd,
                icon: AppIcons.check,
                onPressed: c.text.trim().isEmpty && current == null
                    ? null
                    : () =>
                          Navigator.of(sheet)
                              .pop(ScanWatermark(text: c.text.trim(), tiled: tiled, opacity: opacity, argb: argb)),
              ),
            ],
          ),
        ),
      );
    },
  ).whenComplete(() => _disposeLater(c));
}
