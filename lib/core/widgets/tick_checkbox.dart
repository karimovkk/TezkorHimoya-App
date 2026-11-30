import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Animatsiyali belgilash katakchasi — web'dagi `components/CheckBox.tsx`
/// (globals.css "wp-cbx") ning aniq nusxasi, ranglari logodan.
///
/// - Katakcha 22 px, chegarasi 2.2 px, burchagi 6 px, ichi doim shaffof.
/// - Belgilanganda "✓" chiziladi: qisqa qismi 0–200 ms, uzun qismi
///   200–400 ms (`Curves.ease`). Uzun qism katakcha burchagidan tashqariga
///   chiqadi va chegarani "kesib" o'tadi (halo).
/// - Belgi olinganda "✓" darhol yo'qoladi, chegara rangi 200 ms da o'zgaradi.
/// - Xato paydo bo'lganda katakcha bir marta chayqaladi (420 ms).
/// - "Harakatni kamaytirish" yoqilgan bo'lsa — animatsiyasiz.
///
/// Butun qator (katakcha + matn) bosiladi. [label] ichidagi havola
/// (`TextSpan` + `TapGestureRecognizer`) katakchani almashtirmaydi.
class TickCheckbox extends StatefulWidget {
  const TickCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.error = false,
  });

  final bool value;

  /// null — o'chirilgan (shaffofligi 0.55).
  final ValueChanged<bool>? onChanged;
  final Widget label;

  /// Xato holati (belgilanmagan bo'lsa qizil chegara va matn).
  final bool error;

  @override
  State<TickCheckbox> createState() => _TickCheckboxState();
}

class _TickCheckboxState extends State<TickCheckbox> with TickerProviderStateMixin {
  static const _box = 22.0;

  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  /// translateX: 0 → −3 → +3 → −2 → 0 px (22/26/26/26 % ulushlar).
  late final Animation<double> _dx = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -3.0).chain(CurveTween(curve: Curves.ease)), weight: 22),
    TweenSequenceItem(tween: Tween(begin: -3.0, end: 3.0).chain(CurveTween(curve: Curves.ease)), weight: 26),
    TweenSequenceItem(tween: Tween(begin: 3.0, end: -2.0).chain(CurveTween(curve: Curves.ease)), weight: 26),
    TweenSequenceItem(tween: Tween(begin: -2.0, end: 0.0).chain(CurveTween(curve: Curves.ease)), weight: 26),
  ]).animate(_shake);

  bool _pressed = false;
  bool _reduce = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (!_initialized) {
      _initialized = true;
      // Web'da belgilangan holatda chizilganda ham "✓" animatsiyasi o'ynaydi.
      if (widget.value) _reduce ? _draw.value = 1 : _draw.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(TickCheckbox old) {
    super.didUpdateWidget(old);
    if (!old.value && widget.value) {
      _reduce ? _draw.value = 1 : _draw.forward(from: 0);
    } else if (old.value && !widget.value) {
      _draw.value = 0; // teskari o'ynalmaydi — darhol yo'qoladi
    }
    if (!old.error && widget.error && !widget.value && !_reduce) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _draw.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _toggle() => widget.onChanged?.call(!widget.value);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = widget.onChanged != null;
    final err = widget.error && !widget.value;
    // Bo'sh katakcha chegarasi: ekranda aniq ko'rinsin (kontrast ≥ 3:1).
    final idle = cs.onSurfaceVariant.withValues(alpha: 0.75);
    final border = widget.value
        ? cs.primary
        : err
        ? cs.error
        : (enabled && _pressed)
        ? cs.primary
        : idle;
    final textColor = err ? cs.error : cs.onSurface;

    // Yorliq katakcha bilan bitta semantik tugun: "Roziman, belgilangan".
    return MergeSemantics(
      child: Semantics(
        checked: widget.value,
        enabled: enabled,
        onTap: enabled ? _toggle : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _toggle : null,
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: AnimatedBuilder(
                        animation: _dx,
                        builder: (context, child) => Transform.translate(offset: Offset(_dx.value, 0), child: child),
                        child: TweenAnimationBuilder<Color?>(
                          tween: ColorTween(end: border),
                          duration: _reduce ? Duration.zero : const Duration(milliseconds: 200),
                          curve: Curves.ease,
                          builder: (context, color, _) => CustomPaint(
                            size: const Size.square(_box),
                            painter: _TickPainter(progress: _draw, border: color ?? border, tick: cs.primary),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: DefaultTextStyle.merge(
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: textColor, height: 1.5),
                        child: widget.label,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Katakcha va "✓" (web: ikki aylantirilgan to'rtburchak, balandligi o'sadi).
class _TickPainter extends CustomPainter {
  _TickPainter({required this.progress, required this.border, required this.tick}) : super(repaint: progress);

  final Animation<double> progress;
  final Color border;
  final Color tick;

  static const _short = Interval(0, 0.5, curve: Curves.ease);
  static const _long = Interval(0.5, 1, curve: Curves.ease);

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.width;
    final t = progress.value;
    final s = _short.transform(t) * 0.5 * h; // qisqa qism: 0 → 0.5h
    final l = _long.transform(t) * 1.2 * h; // uzun qism: 0 → 1.2h
    final outer = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    final longOrigin = Offset(0.51 * h, 0.82 * h);
    const longAngle = -3 * math.pi / 4;

    // 1. Chegara. Uzun qism kesib o'tgan joyda chegara kesiladi ("halo", web'da
    // box-shadow). Geometrik ayirish: alohida qatlam (saveLayer) va
    // BlendMode.clear kerak emas — har qanday fonda ishlaydi, birinchi kadrda
    // qotmaydi.
    var ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(outer)
      ..addRRect(outer.deflate(0.1 * h));
    if (l > 0) {
      ring = Path.combine(PathOperation.difference, ring, _strip(h, longOrigin, longAngle, l, grow: 0.05 * h));
    }
    canvas.drawPath(ring, Paint()..color = border);

    // 2. Avval uzun, keyin qisqa qism (web'dagi ::before, ::after tartibi).
    final p = Paint()..color = tick;
    if (l > 0) canvas.drawPath(_strip(h, longOrigin, longAngle, l), p);
    if (s > 0) canvas.drawPath(_strip(h, Offset(0.15 * h, 0.47 * h), -math.pi / 4, s), p);
  }

  /// [origin] dan [angle] burchak bo'yicha o'sadigan, eni 0.2h li tasma.
  static Path _strip(double h, Offset origin, double angle, double len, {double grow = 0}) {
    final c = math.cos(angle);
    final sn = math.sin(angle);
    // Aylantirish + siljitish (ustun bo'yicha 4x4 matritsa): canvas.translate, keyin rotate.
    final m = Float64List.fromList([c, sn, 0, 0, -sn, c, 0, 0, 0, 0, 1, 0, origin.dx, origin.dy, 0, 1]);
    final local = Path()
      ..addRRect(RRect.fromLTRBR(-grow, -grow, 0.2 * h + grow, len + grow, Radius.circular(0.04 * h + grow)));
    return local.transform(m);
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.border != border || old.tick != tick;
}
