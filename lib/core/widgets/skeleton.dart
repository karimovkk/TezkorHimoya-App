import 'package:flutter/foundation.dart' show ValueListenable, visibleForTesting;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// Yuklanish "skeleti": kontent shaklidagi och to'rtburchak, ustidan yorug'
/// to'lqin o'tib turadi. "Harakatni kamaytirish" yoqilsa (Android ham, iOS
/// ham) — to'lqinsiz.
///
/// Ekrandagi hamma skelet bitta umumiy to'lqin soatidan yuradi (2026-11-21,
/// issiqlik tekshiruvi: avval har quti o'z animatsiyasi bilan — bir sahifada
/// 48 ta ticker edi). Ko'rinishi o'sha: har quti o'z enida chapdan o'ngga
/// 1,4 s da o'tadigan to'lqin, hammasi bir maromda. Har kadrda faqat qayta
/// chiziladi (vidjet qayta qurilmaydi). Ko'rinmasa (boshqa tab, ustida
/// sahifa — `TickerMode`) quti soatdan chiqadi; ko'rinadigan skelet
/// qolmasa — soat to'xtaydi.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  /// To'lqinning bir o'tishi.
  static const period = Duration(milliseconds: 1400);

  /// Umumiy to'lqin soati yurib turibdimi — testlar uchun.
  @visibleForTesting
  static bool get debugShimmerRunning => _Shimmer.instance._ticker?.isActive ?? false;

  /// Soatga yozilgan (ko'rinib turgan, harakatli) skeletlar soni — testlar uchun.
  @visibleForTesting
  static int get debugShimmerUsers => _Shimmer.instance._users;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

/// Hamma skeletlar uchun bitta to'lqin: bitta `Ticker`, qiymati 0..1
/// ([Skeleton.period] bo'yicha). Birinchi foydalanuvchi kelganda boshlanadi,
/// oxirgisi ketganda to'xtaydi (keyingi safar yana 0 dan).
class _Shimmer extends ChangeNotifier implements ValueListenable<double> {
  _Shimmer._();

  static final instance = _Shimmer._();

  Ticker? _ticker;
  int _users = 0;
  double _value = 0;

  @override
  double get value => _value;

  void join() {
    _users++;
    if (_users > 1) return;
    _value = 0;
    final ticker = _ticker ??= Ticker(_tick, debugLabel: 'Skeleton');
    if (!ticker.isActive) ticker.start();
  }

  void leave() {
    if (_users == 0) return;
    _users--;
    if (_users == 0) _ticker?.stop(canceled: true);
  }

  void _tick(Duration elapsed) {
    final period = Skeleton.period.inMicroseconds;
    _value = (elapsed.inMicroseconds % period) / period;
    notifyListeners();
  }
}

class _SkeletonState extends State<Skeleton> {
  /// Shu qutining to'lqin holati: soatga ulanganda — umumiy to'lqin, aks
  /// holda joyida turadi ("Harakatni kamaytirish"da — 0, ya'ni to'lqinsiz).
  final _phase = ValueNotifier<double>(0);
  ValueListenable<TickerModeData>? _mode;
  bool _joined = false;
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotionOf(context);
    final next = TickerMode.getValuesNotifier(context);
    if (!identical(next, _mode)) {
      _mode?.removeListener(_sync);
      _mode = next..addListener(_sync);
    }
    _sync();
  }

  @override
  void activate() {
    super.activate();
    _sync();
  }

  @override
  void deactivate() {
    _leave();
    super.deactivate();
  }

  @override
  void dispose() {
    _leave();
    _mode?.removeListener(_sync);
    _phase.dispose();
    super.dispose();
  }

  /// Ko'rinib turgan va harakatli bo'lsa — umumiy soatda, aks holda — yo'q.
  /// Vidjet qayta qurilmaydi: faqat bo'yoq qiymati o'zgaradi.
  void _sync() {
    final want = mounted && !_reduce && (_mode?.value.enabled ?? true);
    if (want == _joined) {
      if (_reduce) _phase.value = 0;
      return;
    }
    if (!want) {
      _leave();
      return;
    }
    _joined = true;
    _Shimmer.instance
      ..addListener(_follow)
      ..join();
    _follow();
  }

  void _follow() => _phase.value = _Shimmer.instance.value;

  void _leave() {
    if (!_joined) return;
    _joined = false;
    _Shimmer.instance
      ..removeListener(_follow)
      ..leave();
    if (_reduce) _phase.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final base = dark ? theme.colorScheme.surfaceContainerHigh : theme.colorScheme.surfaceContainer;
    final shine = dark ? theme.colorScheme.surfaceContainerHighest : theme.colorScheme.surfaceContainerLowest;
    return CustomPaint(
      painter: _SkeletonPainter(phase: _phase, base: base, shine: shine, radius: widget.radius),
      // O'lcham avvalgidek `Container` qoidasi bilan: eni berilmasa — mavjud joyning
      // hammasi (cheksiz joyda — 0). `SizedBox` bunda 0 bo'lib qolardi.
      // ignore: sized_box_for_whitespace
      child: Container(width: widget.width, height: widget.height),
    );
  }
}

/// Skelet qutisi: yumaloq burchakli to'rtburchak, ustida chapdan o'ngga
/// o'tadigan yorug' to'lqin ([phase] 0..1; 0 — to'lqin hali chap chetda
/// ko'rinmaydi, quti asosiy rangda).
class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter({required this.phase, required this.base, required this.shine, required this.radius})
    : super(repaint: phase);

  final ValueListenable<double> phase;
  final Color base;
  final Color shine;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final t = phase.value * 2 - 0.5; // -0.5 → 1.5: to'lqin chapdan o'ngga
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [base, shine, base],
        stops: [(t - 0.3).clamp(0.0, 1.0), t.clamp(0.0, 1.0), (t + 0.3).clamp(0.0, 1.0)],
      ).createShader(rect);
    canvas.drawRRect(BorderRadius.circular(radius).toRRect(rect), paint);
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) =>
      !identical(old.phase, phase) || old.base != base || old.shine != shine || old.radius != radius;
}
