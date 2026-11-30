import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

/// Filtr yoki ko'rinish almashganda mazmunni silliq almashtiradi (2026-11-24,
/// egasi: "filter yoqilsa sekin silliq yuklansin, foydalanuvchiga bilinsin").
///
/// [filterKey] o'zgarganda eski mazmun tez so'nadi, yangisi biroz kechikib
/// paydo bo'ladi va [rise] pt pastdan joyiga ko'tariladi. Ikkalasi tepaga
/// tekislangan qatlamda ([alignment]); balandlik farqi sakramaydi — silliq
/// o'zgaradi (o'tish paytida ikkalasining kattasi, keyin yangisiga). Kalit
/// o'zgarmasa (ma'lumot yangilandi) — mazmun joyida yangilanadi, harakatsiz.
/// "Harakatni kamaytirish"da — darhol almashadi. Tinch turganda kadr yo'q.
///
/// Ishlatilishi (ro'yxatli sahifa — `ListView`/`Column` ichida):
///
/// ```dart
/// CapsuleFilterBar<TaskFilter>(items: …, value: _filter, onChanged: …),
/// const SizedBox(height: 12),
/// FilterSwitcher(
///   filterKey: _filter,
///   child: Column(children: [for (final t in shown) TaskCard(t)]),
/// ),
/// ```
///
/// `CustomScrollView` sahifalarida: qisqa (oddiy) mazmun —
/// `SliverToBoxAdapter(child: FilterSwitcher(...))`; uzun, yalqov ro'yxat
/// (`SliverList`) — [SliverFilterSwitcher].
class FilterSwitcher extends StatelessWidget {
  const FilterSwitcher({
    super.key,
    required this.filterKey,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
    this.alignment = Alignment.topCenter,
    this.rise = 12,
  });

  /// Tanlangan filtr (yoki ko'rinish): o'zgarsa — almashish harakati.
  final Object? filterKey;
  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  /// Yangi mazmun shuncha pt pastdan ko'tariladi.
  final double rise;

  /// Yangi mazmun: o'tishning shu qismidan keyin paydo bo'ladi.
  static const _inCurve = Interval(0.25, 1, curve: Curves.easeOutCubic);

  /// Eski mazmun: o'tishning birinchi yarmida so'nadi (teskari yo'nalishda).
  static const _outCurve = Interval(0.5, 1, curve: Curves.easeIn);

  @override
  Widget build(BuildContext context) {
    final keyed = KeyedSubtree(key: ValueKey<Object?>(filterKey), child: child);
    if (reduceMotionOf(context) || duration == Duration.zero) return keyed;
    final lift = rise;
    return MotionSize(
      duration: duration,
      alignment: alignment,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: _inCurve,
        switchOutCurve: _outCurve,
        // Eski mazmun ostida, yangisi ustida. Qatlamlar o'ralmaydi — chiqayotgan
        // mazmunning holati saqlanadi (bosish va ekran o'quvchi — [_SwitchLayer]).
        // `passthrough`: mazmun ota-onadan kelgan o'lchovni oladi — o'ralmagandagidek joylashadi.
        layoutBuilder: (current, previous) =>
            Stack(alignment: alignment, fit: StackFit.passthrough, children: [...previous, ?current]),
        transitionBuilder: (child, animation) => _SwitchLayer(animation: animation, rise: lift, child: child),
        child: keyed,
      ),
    );
  }
}

/// Bitta qatlam: shaffoflik [animation] bo'yicha; kirayotgan mazmun pastdan
/// ko'tariladi, chiqayotgani joyida so'nadi. Qatlam turi kirish va chiqishda
/// bir xil — chiqayotgan mazmunning holati (rasm, animatsiya) saqlanadi.
class _SwitchLayer extends AnimatedWidget {
  const _SwitchLayer({required Animation<double> animation, required this.rise, required this.child})
    : super(listenable: animation);

  final double rise;
  final Widget child;

  Animation<double> get _a => listenable as Animation<double>;

  @override
  Widget build(BuildContext context) {
    final t = _a.value;
    final leaving = _a.status == AnimationStatus.reverse || _a.status == AnimationStatus.dismissed;
    final dy = leaving ? 0.0 : rise * (1 - t);
    return IgnorePointer(
      ignoring: leaving,
      child: ExcludeSemantics(
        excluding: leaving,
        child: Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, dy), child: child),
        ),
      ),
    );
  }
}

/// [FilterSwitcher] ning sliver varianti — `CustomScrollView` ichidagi uzun,
/// yalqov ro'yxat (`SliverList`) uchun: [filterKey] o'zgarganda yangi ro'yxat
/// silliq paydo bo'ladi (so'nib kiradi; eski ro'yxat darhol o'rnini
/// bo'shatadi — sliverlarni ustma-ust qo'yib bo'lmaydi). "Harakatni
/// kamaytirish"da — darhol. Tinch turganda kadr yo'q.
///
/// ```dart
/// SliverFilterSwitcher(
///   filterKey: _filter,
///   sliver: SliverList.builder(itemCount: shown.length, itemBuilder: …),
/// ),
/// ```
class SliverFilterSwitcher extends StatefulWidget {
  const SliverFilterSwitcher({
    super.key,
    required this.filterKey,
    required this.sliver,
    this.duration = const Duration(milliseconds: 260),
  });

  final Object? filterKey;
  final Widget sliver;
  final Duration duration;

  @override
  State<SliverFilterSwitcher> createState() => _SliverFilterSwitcherState();
}

class _SliverFilterSwitcherState extends State<SliverFilterSwitcher> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration, value: 1);
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(SliverFilterSwitcher old) {
    super.didUpdateWidget(old);
    _c.duration = widget.duration;
    if (old.filterKey != widget.filterKey) {
      if (reduceMotionOf(context) || widget.duration == Duration.zero) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverFadeTransition(
    opacity: _fade,
    sliver: KeyedSubtree(key: ValueKey<Object?>(widget.filterKey), child: widget.sliver),
  );
}
