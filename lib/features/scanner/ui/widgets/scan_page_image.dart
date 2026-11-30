import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;

/// Skanerlangan sahifa rasmi: berilgan joyga nisbati saqlanib sig'adi va
/// [turns] chorak buriladi — burilish silliq aylanadi (har burchakda ham joyga
/// sig'adi; "Harakatni kamaytirish"da darhol). Rasm joy o'lchamida o'qiladi
/// (`ResizeImage`) — 30 sahifali skan ham xotirani to'ldirmaydi. Rasm
/// almashganda (filtr, kesish natijasi) eski va yangisi silliq almashadi.
class ScanPageImage extends StatefulWidget {
  const ScanPageImage({
    super.key,
    required this.page,
    this.turns = 0,
    this.shadow = true,
    this.sharpness = 1,
    this.live,
  });

  final DocScanPage page;
  final int turns;

  /// Jonli ko'rinish (filtr tanlanganda, to'liq natija tayyorlanguncha) — fayl o'rniga.
  final ui.Image? live;

  /// Varaq soyasi (ro'yxatda).
  final bool shadow;

  /// O'qish aniqligi: joy × ekran zichligi × [sharpness] (kattalashtiriladigan ko'rinishda > 1).
  final double sharpness;

  /// Rasmni o'qish o'lchami (piksel, uzun tomoni): 128 ga yaxlitlanadi
  /// (o'lcham biroz o'zgarganda qayta o'qilmasin), rasmning o'zidan katta emas.
  static int decodeSide(Size box, double dpr, DocScanPage page, {double sharpness = 1}) {
    final want = (math.max(box.width, box.height) * dpr * sharpness).ceil();
    final bucket = ((want + 127) ~/ 128) * 128;
    final own = math.max(page.width, page.height);
    return math.max(64, own > 0 ? math.min(bucket, own) : bucket);
  }

  /// [page] ning [side] o'lchamdagi rasmi (kesh kaliti — yo'l va o'lcham).
  static ImageProvider providerOf(DocScanPage page, int side) => _used.putIfAbsent(
    '${page.path}\u0000$side',
    () => ResizeImage(FileImage(File(page.path)), width: side, height: side, policy: ResizeImagePolicy.fit),
  );

  /// Shu ko'rib chiqishda o'qilgan rasmlar (yo'l va o'lcham → kesh kaliti); har
  /// qayta qurishda yangi obyekt yaratilmaydi.
  static final _used = <String, ImageProvider>{};

  /// Ko'rib chiqish yopildi: sahifa rasmlari umumiy keshdan chiqariladi (30 ta
  /// sahifa va to'liq ekran rasmlari xotirada qolib ketmasin).
  static void evictAll() {
    final used = _used.values.toList();
    _used.clear();
    for (final p in used) {
      unawaited(p.evict());
    }
  }

  @override
  State<ScanPageImage> createState() => _ScanPageImageState();
}

class _ScanPageImageState extends State<ScanPageImage> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late double _from = widget.turns.toDouble();
  late double _to = widget.turns.toDouble();

  @override
  void didUpdateWidget(ScanPageImage old) {
    super.didUpdateWidget(old);
    if (old.turns == widget.turns) return;
    // Doim soat yo'nalishida (3 → 0 ham oldinga): eng qisqa oldinga yo'l.
    final delta = (widget.turns - old.turns) % 4;
    final current = _value;
    _from = current;
    _to = current + delta;
    if (reduceMotionOf(context)) {
      _from = _to;
      _spin.value = 1;
    } else {
      _spin.forward(from: 0);
    }
  }

  double get _value => _from + (_to - _from) * Curves.easeOutCubic.transform(_spin.value);

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final page = widget.page;
    final live = widget.live;
    // O'lchami noma'lum bo'lsa — A4.
    final w = live != null ? live.width.toDouble() : (page.width > 0 ? page.width.toDouble() : 210.0);
    final h = live != null ? live.height.toDouble() : (page.height > 0 ? page.height.toDouble() : 297.0);
    final motion = reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 240);
    return LayoutBuilder(
      builder: (context, c) {
        final box = Size(c.maxWidth, c.maxHeight);
        if (!box.width.isFinite || !box.height.isFinite || box.isEmpty) return const SizedBox.shrink();
        final provider = ScanPageImage.providerOf(
          page,
          ScanPageImage.decodeSide(box, dpr, page, sharpness: widget.sharpness),
        );
        final image = _FadeImage(
          provider: provider,
          live: live,
          duration: motion,
          error: ColoredBox(
            color: DocPalette.paper,
            child: Center(child: Icon(AppIcons.image, color: cs.onSurfaceVariant)),
          ),
        );
        final paper = DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(border: Border.all(color: DocPalette.ink.withValues(alpha: 0.06), width: 0.5)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DocPalette.paper,
              boxShadow: widget.shadow ? DocPalette.sheetShadow(0.8) : null,
            ),
            child: image,
          ),
        );
        // Kesilgan sahifa nisbati o'zgarsa, varaq ham silliq o'zgaradi.
        return TweenAnimationBuilder<Size?>(
          tween: SizeTween(end: Size(w, h)),
          duration: motion,
          curve: Curves.easeOutCubic,
          child: paper,
          builder: (context, size, child) {
            final pw = size?.width ?? w;
            final ph = size?.height ?? h;
            return AnimatedBuilder(
              animation: _spin,
              child: child,
              builder: (context, child) {
                final angle = _value * math.pi / 2;
                final cos = math.cos(angle).abs();
                final sin = math.sin(angle).abs();
                final bw = pw * cos + ph * sin;
                final bh = pw * sin + ph * cos;
                final s = math.min(box.width / bw, box.height / bh);
                return Center(
                  child: Transform.rotate(
                    angle: angle,
                    child: SizedBox(width: pw * s, height: ph * s, child: child),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Rasm: yangisi tayyor bo'lgach eskisi ustidan silliq paydo bo'ladi (oq
/// "miltillash"siz); birinchi rasm — darhol. [live] berilsa — u (fayl emas).
/// Faqat almashish paytida kadr so'raladi.
class _FadeImage extends StatefulWidget {
  const _FadeImage({required this.provider, required this.live, required this.duration, required this.error});

  final ImageProvider provider;
  final ui.Image? live;
  final Duration duration;
  final Widget error;

  @override
  State<_FadeImage> createState() => _FadeImageState();
}

class _FadeImageState extends State<_FadeImage> with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(vsync: this, duration: widget.duration, value: 1)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && _leaving != null) setState(_dropLeaving);
    });
  ImageStream? _stream;
  ImageStreamListener? _listener;

  /// Egasidan kelgan jonli rasm (o'zi emas — nusxasi chiziladi, egasi uni bo'shatishi mumkin).
  ui.Image? _liveSource;
  ui.Image? _shown;
  bool _shownOwned = false;
  ui.Image? _leaving;
  bool _leavingOwned = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(_FadeImage old) {
    super.didUpdateWidget(old);
    _fade.duration = widget.duration;
    if (old.provider != widget.provider || old.live != widget.live) _resolve();
  }

  void _resolve() {
    final live = widget.live;
    if (live != null) {
      _stop();
      if (identical(live, _liveSource)) return;
      _liveSource = live;
      _show(live.clone(), owned: true);
      return;
    }
    _liveSource = null;
    final stream = widget.provider.resolve(createLocalImageConfiguration(context));
    if (_stream?.key != null && stream.key == _stream?.key) return;
    _stop();
    _stream = stream;
    final listener = ImageStreamListener(
      (info, sync) {
        final image = info.image.clone();
        info.dispose();
        if (!mounted) {
          image.dispose();
          return;
        }
        _show(image, owned: true, instant: sync && _shown == null);
      },
      onError: (_, _) {
        if (mounted && _shown == null) setState(() => _failed = true);
      },
    );
    _listener = listener;
    stream.addListener(listener);
  }

  void _show(ui.Image next, {required bool owned, bool instant = false}) {
    if (identical(next, _shown)) return;
    _dropLeaving();
    final previous = _shown;
    if (previous != null && !instant && widget.duration > Duration.zero) {
      _leaving = previous;
      _leavingOwned = _shownOwned;
      unawaited(_fade.forward(from: 0));
    } else {
      if (previous != null && _shownOwned) previous.dispose();
      _fade.value = 1;
    }
    setState(() {
      _shown = next;
      _shownOwned = owned;
      _failed = false;
    });
  }

  void _dropLeaving() {
    final leaving = _leaving;
    if (leaving != null && _leavingOwned) leaving.dispose();
    _leaving = null;
  }

  void _stop() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _listener = null;
    _stream = null;
  }

  @override
  void dispose() {
    _stop();
    _fade.dispose();
    _dropLeaving();
    if (_shownOwned) _shown?.dispose();
    _shown = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final leaving = _leaving;
    if (shown == null) return _failed ? widget.error : const SizedBox.expand();
    return Stack(
      fit: StackFit.expand,
      children: [
        if (leaving != null) RawImage(image: leaving, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
        FadeTransition(
          opacity: _fade,
          child: RawImage(image: shown, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
        ),
      ],
    );
  }
}
