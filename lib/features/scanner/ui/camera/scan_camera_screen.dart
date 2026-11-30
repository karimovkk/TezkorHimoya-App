import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show HapticFeedback, SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// O'zimizning skaner kamerasi (2026-11-24, egasi: "iOS'nikidagi skaner bo'lib qolgan — rasmga olinadi,
/// kesilib ekran o'rtasiga chiqadi, keyin to'g'ridan-to'g'ri o'sha joyni tahrirlash"): to'liq ekran
/// kamera, hujjat ramkasi, chiroq, katta tugma. Bosilganda — oq chaqnash, olingan surat to'xtab qoladi,
/// ustidan ko'k skan chizig'i o'tadi (hujjat chetlari topilib, to'g'rilanadi — `importImages`, iPhone
/// Vision), so'ng darhol tahrir studiyasi ochiladi (oraliq "Saqlash" oynasi yo'q).
class ScanCameraScreen extends ConsumerStatefulWidget {
  const ScanCameraScreen({super.key, this.mode = ScanMode.document, this.fromList = false});

  final ScanMode mode;
  final bool fromList;

  @override
  ConsumerState<ScanCameraScreen> createState() => _ScanCameraScreenState();
}

class _ScanCameraScreenState extends ConsumerState<ScanCameraScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  CameraController? _cam;
  bool _starting = false;
  bool _failed = false;
  FlashMode _flash = FlashMode.off;

  /// Olingan surat (kesilayotganda ko'rsatiladi).
  String? _shot;
  bool _busy = false;

  late final AnimationController _flashFx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_cam?.dispose());
    _flashFx.dispose();
    _sweep.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      final cam = _cam;
      _cam = null;
      if (mounted) setState(() {});
      unawaited(cam?.dispose());
    } else if (state == AppLifecycleState.resumed && _cam == null && _shot == null) {
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    try {
      final cams = await availableCameras();
      final back = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cams.first);
      final cam = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await cam.initialize();
      await cam.setFlashMode(_flash);
      if (!mounted) {
        await cam.dispose();
        return;
      }
      setState(() {
        _cam = cam;
        _failed = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      final denied = e.code.startsWith('CameraAccess');
      if (denied) {
        Navigator.of(context).pop();
        final ctx = rootNavigatorKey.currentContext;
        if (ctx == null || !ctx.mounted) return;
        await ScanLauncher.showScanError(
          ctx,
          DocScanException(e.code == 'CameraAccessRestricted' ? 'camera_restricted' : 'camera_denied'),
        );
        return;
      }
      setState(() => _failed = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _starting = false;
    }
  }

  Future<void> _toggleFlash() async {
    final next = switch (_flash) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.always,
      _ => FlashMode.off,
    };
    setState(() => _flash = next);
    try {
      await _cam?.setFlashMode(next);
    } catch (_) {}
  }

  Future<void> _shoot() async {
    final cam = _cam;
    if (cam == null || _busy || !cam.value.isInitialized || cam.value.isTakingPicture) return;
    final l = AppLocalizations.of(context);
    final reduce = reduceMotionOf(context);
    setState(() => _busy = true);
    unawaited(HapticFeedback.mediumImpact());
    if (!reduce) unawaited(_flashFx.forward(from: 0));
    String? path;
    try {
      final file = await cam.takePicture();
      path = file.path;
      if (!mounted) return;
      setState(() => _shot = path);
      if (!reduce) unawaited(_sweep.repeat());
      final scanner = ref.read(docScannerProvider);
      final pages = await scanner.importImages(
        [path],
        maxPages: 1,
        quality: ScanLimits.quality,
        maxSide: ScanLimits.maxSide,
      );
      if (!mounted) return;
      ref
          .read(scanJobProvider.notifier)
          .put(ScanJob(expected: pages.pages.length, result: Future.value(pages), mode: widget.mode));
      _sweep.stop();
      // Kamera o'rnida — studiya (orqaga kamera emas, oldingi sahifaga qaytiladi).
      GoRouter.of(context).pushReplacement(Routes.scanReviewFor(fromList: widget.fromList));
    } catch (_) {
      if (!mounted) return;
      _sweep.stop();
      setState(() {
        _shot = null;
        _busy = false;
      });
      showSnack(context, l.scannerFailed);
    } finally {
      final p = path;
      if (p != null) unawaited(File(p).delete().then((_) {}, onError: (_) {}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final cam = _cam;
    final ready = cam != null && cam.value.isInitialized;
    final shot = _shot;

    Widget view;
    if (shot != null) {
      view = Stack(
        fit: StackFit.expand,
        children: [
          Image.file(File(shot), fit: BoxFit.cover, gaplessPlayback: true),
          ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
          AnimatedBuilder(
            animation: _sweep,
            builder: (_, _) => CustomPaint(painter: _LinePainter(_sweep.value, cs.primary)),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      l.scannerEditorCameraCropping,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    } else if (ready) {
      final size = cam.value.previewSize;
      view = ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            // Preview o'lchami yotiq beriladi — telefon tik turadi.
            width: size == null ? 1 : math.min(size.width, size.height),
            height: size == null ? 1 : math.max(size.width, size.height),
            child: CameraPreview(cam),
          ),
        ),
      );
    } else {
      view = Center(
        child: _failed
            ? IconButton(
                onPressed: () => unawaited(_start()),
                icon: const Icon(AppIcons.refresh, color: Colors.white, size: 32),
              )
            : const CircularProgressIndicator(color: Colors.white),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            view,
            if (shot == null) const IgnorePointer(child: _FrameGuide()),
            // Oq chaqnash.
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _flashFx,
                builder: (_, _) {
                  final v = _flashFx.value;
                  final a = v == 0 || v == 1 ? 0.0 : (v < 0.25 ? v / 0.25 : 1 - (v - 0.25) / 0.75);
                  return ColoredBox(color: Colors.white.withValues(alpha: a * 0.85));
                },
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                          onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
                          icon: const Icon(AppIcons.close, color: Colors.white),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: l.scannerEditorCameraFlash,
                          onPressed: ready && !_busy ? () => unawaited(_toggleFlash()) : null,
                          icon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                AppIcons.lightningFill,
                                color: _flash == FlashMode.off ? Colors.white70 : const Color(0xFFFFD23F),
                              ),
                              if (_flash != FlashMode.off)
                                Padding(
                                  padding: const EdgeInsets.only(left: 2),
                                  child: Text(
                                    _flash == FlashMode.auto ? 'A' : '',
                                    style: const TextStyle(color: Color(0xFFFFD23F), fontWeight: FontWeight.w700),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (shot == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        l.scannerEditorCameraHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          shadows: [Shadow(blurRadius: 6, color: Colors.black54)],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _Shutter(
                      label: l.scannerEditorCameraShoot,
                      busy: _busy,
                      onTap: ready && !_busy ? () => unawaited(_shoot()) : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hujjat ramkasi: to'rt burchak belgisi (A4 nisbatida).
class _FrameGuide extends StatelessWidget {
  const _FrameGuide();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = c.maxWidth * 0.8;
      final h = math.min(w * 1.414, c.maxHeight * 0.62);
      return Center(
        child: SizedBox(
          width: h / 1.414,
          height: h,
          child: CustomPaint(painter: _CornersPainter()),
        ),
      );
    },
  );
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final len = size.shortestSide * 0.12;
    final w = size.width, h = size.height;
    for (final (x, y, sx, sy) in [(0.0, 0.0, 1.0, 1.0), (w, 0.0, -1.0, 1.0), (0.0, h, 1.0, -1.0), (w, h, -1.0, -1.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + sy * len)
          ..lineTo(x, y)
          ..lineTo(x + sx * len, y),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_CornersPainter old) => false;
}

/// Kesilayotganda yuqoridan pastga o'tuvchi ko'k chiziq.
class _LinePainter extends CustomPainter {
  _LinePainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final y = Curves.easeInOut.transform(t) * size.height;
    canvas.drawRect(
      Rect.fromLTRB(0, y - 10, size.width, y + 10),
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = Color.lerp(color, Colors.white, 0.4)!
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.t != t;
}

/// Katta oq tugma (bosilganda kichrayadi).
class _Shutter extends StatefulWidget {
  const _Shutter({required this.label, required this.busy, required this.onTap});

  final String label;
  final bool busy;
  final VoidCallback? onTap;

  @override
  State<_Shutter> createState() => _ShutterState();
}

class _ShutterState extends State<_Shutter> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: SizedBox.square(
          dimension: 84,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: AnimatedScale(
                scale: _down ? 0.86 : 1,
                duration: motionDurationOf(context, const Duration(milliseconds: 110)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.onTap == null && !widget.busy ? Colors.white38 : Colors.white,
                  ),
                  child: widget.busy
                      ? const Padding(
                          padding: EdgeInsets.all(22),
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black54),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
