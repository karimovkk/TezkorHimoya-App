import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

/// "Yuborilmoqda…" → "Muvaffaqiyatli!" oynasi (2026-11-28, egasi namunasi: "bizning ilovamizda ham shunaqa dizaynda
/// chiqsin — belgilar ChatGPT'da mening uslubimda, ranglari va animatsiyalari bilan; kerakli hamma joyda").
///
/// Pastdan oyna: [task] ishlayotganda — uchayotgan qog'oz samolyot (suzadi, ortida tezlik chiziqlari oqadi),
/// "Yuborilmoqda…" va [text]; tugagach — to'lqinli chetli yashil nishon sakrab chiqadi, ichida ✓ chiziladi (yengil
/// tebranish), [doneTitle], [doneText] va pastda qora "Ajoyib!" tugmasi. Samolyot kamida [minProcessing] ko'rinadi
/// (tez javobda miltillamasin). Kutishda oyna sudrab yoki "orqaga" bilan yopilmaydi.
///
/// Natija — [task] qiymati ("Ajoyib!" bosilgach yoki oyna yopilgach). Xato bo'lsa oyna darhol yopiladi va xato
/// qayta tashlanadi — chaqiruvchi uni o'z joyida ko'rsatadi (maydon ostida, qisqa xabar). Xatoni o'zi holatga
/// yozib, `null` qaytaradigan controller uchun — [failed]: rost bo'lsa oyna darhol yopiladi va qiymat qaytadi
/// (muvaffaqiyat ko'rsatilmaydi). [doneText] — natijadan (masalan, murojaat raqami bilan). "Harakatni
/// kamaytirish"da — harakatsiz.
Future<T> runProcessSheet<T>(
  BuildContext context, {
  required Future<T> Function() task,
  required String text,
  required String doneTitle,
  required String Function(T value) doneText,
  bool Function(T value)? failed,
  String? title,
  String? doneButton,
  Duration minProcessing = const Duration(milliseconds: 900),
}) async {
  final done = Completer<T>();
  // Xato oyna ochiq turganda keladi — tinglovchisiz kelajak uni "ushlanmagan xato" deb yuboradi. Darhol tinglaymiz,
  // xatoning o'zi pastdagi `return` da chaqiruvchiga yetadi.
  unawaited(done.future.then<void>((_) {}, onError: (Object _) {}));
  await showActionSheet<void>(
    context,
    enableDrag: false,
    builder: (_) => ProcessSheet<T>(
      task: task,
      title: title,
      text: text,
      doneTitle: doneTitle,
      doneText: doneText,
      failed: failed,
      doneButton: doneButton,
      minProcessing: minProcessing,
      completer: done,
    ),
  );
  return done.future;
}

/// Faqat "Muvaffaqiyatli!" qismi — ish boshqa joyda bajarilgan (forma sahifasi yoki oynaning o'zida kutish bor):
/// nishon sakrab chiqadi, [title], [text] va "Ajoyib!". Oyna yopilganda tugaydi.
Future<void> showDoneSheet(BuildContext context, {required String title, required String text, String? button}) {
  final done = Completer<void>();
  return showActionSheet<void>(
    context,
    builder: (_) => ProcessSheet<void>(
      task: () async {},
      text: '',
      doneTitle: title,
      doneText: (_) => text,
      doneButton: button,
      completer: done,
      startDone: true,
    ),
  );
}

/// [runProcessSheet] oynasining tarkibi (testlar va ko'rinish uchun ochiq).
class ProcessSheet<T> extends StatefulWidget {
  const ProcessSheet({
    super.key,
    required this.task,
    required this.text,
    required this.doneTitle,
    required this.doneText,
    required this.completer,
    this.failed,
    this.title,
    this.doneButton,
    this.minProcessing = const Duration(milliseconds: 900),
    this.startDone = false,
  });

  final Future<T> Function() task;
  final String? title;
  final String text;
  final String doneTitle;
  final String Function(T value) doneText;
  final bool Function(T value)? failed;
  final String? doneButton;
  final Duration minProcessing;
  final Completer<T> completer;

  /// Darhol muvaffaqiyat holatida ochiladi ([showDoneSheet]).
  final bool startDone;

  /// Belgilar (ChatGPT'da egasi uslubida, `design/process/` → `assets/images/process/`).
  static const plane = 'assets/images/process/plane.png';
  static const badge = 'assets/images/process/badge.png';

  @override
  State<ProcessSheet<T>> createState() => _ProcessSheetState<T>();
}

class _ProcessSheetState<T> extends State<ProcessSheet<T>> {
  bool _done = false;
  T? _value;

  @override
  void initState() {
    super.initState();
    if (widget.startDone) {
      _done = true;
      unawaited(HapticFeedback.mediumImpact());
    } else {
      // Qurish tugagach: vazifa controller holatini o'zgartiradi (qurish paytida mumkin emas).
      scheduleMicrotask(() => unawaited(_run()));
    }
  }

  Future<void> _run() async {
    final started = DateTime.now();
    // "Harakatni kamaytirish"da samolyot uchmaydi — kutish ham yo'q (natija darhol).
    final minimum = mounted && reduceMotionOf(context) ? Duration.zero : widget.minProcessing;
    try {
      final value = await widget.task();
      // Controller xatoni o'zi ko'rsatadi — oyna darhol yopiladi.
      if (widget.failed?.call(value) ?? false) {
        if (!widget.completer.isCompleted) widget.completer.complete(value);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      final left = minimum - DateTime.now().difference(started);
      if (left > Duration.zero) await Future<void>.delayed(left);
      if (!mounted) {
        if (!widget.completer.isCompleted) widget.completer.complete(value);
        return;
      }
      unawaited(HapticFeedback.mediumImpact());
      setState(() {
        _value = value;
        _done = true;
      });
    } catch (e, st) {
      if (!widget.completer.isCompleted) widget.completer.completeError(e, st);
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _finish() {
    if (!widget.completer.isCompleted) widget.completer.complete(_value as T);
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    // Oyna boshqa yo'l bilan yopildi (muvaffaqiyatdan keyin) — natija baribir qaytadi.
    if (_done && !widget.completer.isCompleted) widget.completer.complete(_value as T);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final title = _done ? widget.doneTitle : (widget.title ?? l.commonProcessing);
    final text = _done ? widget.doneText(_value as T) : widget.text;
    final motion = motionDurationOf(context, const Duration(milliseconds: 320));
    return PopScope(
      canPop: _done,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _done && !widget.completer.isCompleted) widget.completer.complete(_value as T);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 132,
              child: AnimatedSwitcher(
                duration: motion,
                transitionBuilder: (child, a) => FadeTransition(opacity: a, child: child),
                child: _done
                    ? const ProcessBadge(key: ValueKey('process-done'))
                    : const ProcessPlane(key: ValueKey('process-busy')),
              ),
            ),
            const SizedBox(height: 18),
            // Matn bo'yi o'zgarsa (bir qatordan ikki qatorga) oyna silliq o'sadi.
            MotionSize(
              duration: motion,
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: motion,
                child: Column(
                  key: ValueKey(_done),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: FitText(
                        title,
                        minScale: 0.7,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (text.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        text,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            // Tugma kutishda ham joyida (ko'rinmas, bosilmaydi) — chiqqanda oyna sakramaydi; bo'yi matn kattaligiga qarab.
            AnimatedOpacity(
              opacity: _done ? 1 : 0,
              duration: motion,
              child: IgnorePointer(
                ignoring: !_done,
                child: _DoneButton(label: widget.doneButton ?? l.commonDoneNice, onPressed: _finish),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Qora kapsula tugma ("Ajoyib!").
class _DoneButton extends StatelessWidget {
  const _DoneButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final bg = dark ? Colors.white : AppColors.brandInk;
    final fg = dark ? AppColors.brandInk : Colors.white;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 148, minHeight: 48),
        child: FilledButton(
          key: const ValueKey('process-done-button'),
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
          ),
          onPressed: onPressed,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

/// Uchayotgan qog'oz samolyot: yuqori-o'ngga yengil suzadi va biroz og'adi, ortida (pastki chapda) uchta tezlik chizig'i
/// navbat bilan oqib so'nadi. "Harakatni kamaytirish"da — harakatsiz.
class ProcessPlane extends StatefulWidget {
  const ProcessPlane({super.key});

  @override
  State<ProcessPlane> createState() => _ProcessPlaneState();
}

class _ProcessPlaneState extends State<ProcessPlane> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      unawaited(_c.repeat());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          final wave = math.sin(t * 2 * math.pi);
          return SizedBox(
            width: 150,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrailPainter(t: t, color: cs.primary, ink: cs.onSurface),
                  ),
                ),
                Transform.translate(
                  offset: Offset(4 + wave * 4, -wave * 5),
                  child: Transform.rotate(angle: wave * 0.05, child: child),
                ),
              ],
            ),
          );
        },
        child: Image.asset(ProcessSheet.plane, width: 104, height: 104, filterQuality: FilterQuality.medium),
      ),
    );
  }
}

/// Tezlik chiziqlari: samolyot ortidan pastki chapga uchta qisqa yumaloq chiziq, har biri o'z vaqtida cho'zilib so'nadi.
class _TrailPainter extends CustomPainter {
  _TrailPainter({required this.t, required this.color, required this.ink});

  final double t;
  final Color color;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    // Samolyot burni yuqori-o'ngga: chiziqlar pastki chapdan, shu yo'nalishga parallel.
    const dir = Offset(0.78, -0.62);
    final lines = [
      (start: c + const Offset(-56, 22), len: 26.0, phase: 0.0, col: color),
      (start: c + const Offset(-44, 38), len: 18.0, phase: 0.33, col: ink),
      (start: c + const Offset(-62, 6), len: 14.0, phase: 0.66, col: color),
    ];
    for (final line in lines) {
      final p = (t + line.phase) % 1.0;
      final opacity = math.sin(p * math.pi).clamp(0.0, 1.0);
      final shift = (p - 0.5) * 14;
      final from = line.start + dir * shift;
      final to = from + dir * (line.len * (0.6 + 0.4 * opacity));
      final paint = Paint()
        ..color = line.col.withValues(alpha: 0.85 * opacity)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => old.t != t || old.color != color || old.ink != ink;
}

/// To'lqinli chetli yashil nishon: kichikdan sakrab chiqadi (yengil burilish bilan), so'ng ichida oq ✓ chiziladi.
class ProcessBadge extends StatefulWidget {
  const ProcessBadge({super.key, this.size = 112});

  /// Nishon tomoni (pt).
  final double size;

  @override
  State<ProcessBadge> createState() => _ProcessBadgeState();
}

class _ProcessBadgeState extends State<ProcessBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _c.value = 1;
    } else if (_c.value == 0 && !_c.isAnimating) {
      unawaited(_c.forward());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final pop = Curves.elasticOut.transform((_c.value / 0.6).clamp(0.0, 1.0));
          final check = Curves.easeOutCubic.transform(((_c.value - 0.45) / 0.55).clamp(0.0, 1.0));
          return Transform.rotate(
            angle: (1 - pop) * -0.35,
            child: Transform.scale(
              scale: 0.4 + 0.6 * pop,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child!,
                    CustomPaint(painter: _CheckPainter(progress: check)),
                  ],
                ),
              ),
            ),
          );
        },
        child: Image.asset(ProcessSheet.badge, filterQuality: FilterQuality.medium),
      ),
    );
  }
}

/// Oq ✓ — [progress] ulushigacha chiziladi.
class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.33, w * 0.51)
      ..lineTo(w * 0.45, w * 0.63)
      ..lineTo(w * 0.68, w * 0.39);
    final metric = path.computeMetrics().first;
    final part = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      part,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}
