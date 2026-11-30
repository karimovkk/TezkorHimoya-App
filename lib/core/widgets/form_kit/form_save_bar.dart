import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// [FormSaveBar] holati.
enum FormSaveState {
  /// Tugma bosiladi (yoki [FormSaveBar.onPressed] null — nofaol).
  idle,

  /// Saqlanmoqda: aylana, tugma bosilmaydi.
  busy,

  /// Saqlandi: tugma ✓ doirasiga aylanadi, so'ng [FormSaveBar.onDone].
  done,
}

/// Formaning pastki paneli: BITTA to'liq enli asosiy tugma (52 pt, ko'k).
/// Holatlar: [FormSaveState.idle] — belgi va nom (nom "…" bilan kesilmaydi,
/// sig'masa belgisiz, so'ng bir necha qatorda); [FormSaveState.busy] —
/// nom o'rnida aylana, bosilmaydi; [FormSaveState.done] — tugma silliq
/// torayib ✓ doirasiga aylanadi, [doneHold] dan keyin bir marta [onDone]
/// (masalan, sahifani yopish). "Harakatni kamaytirish"da — darhol ✓.
///
/// Panel sahifa fonida, tepasida ingichka chiziq; uy chizig'i ustida (xavfsiz
/// hudud) va klaviatura chiqsa — uning ustida: `Scaffold.body` dagi
/// `Column` ning oxirida ham (`FormScaffold` shunday qiladi), `Scaffold.
/// bottomNavigationBar` da ham ishlaydi.
///
/// ```dart
/// FormSaveBar(
///   label: l.commonSave,
///   state: _saving ? FormSaveState.busy : (_saved ? FormSaveState.done : FormSaveState.idle),
///   onPressed: _valid ? _save : null,
///   onDone: () => context.pop(true),
/// )
/// ```
class FormSaveBar extends StatefulWidget {
  const FormSaveBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.state = FormSaveState.idle,
    this.icon = AppIcons.check,
    this.onDone,
    this.doneHold = const Duration(milliseconds: 650),
    this.caption,
  });

  final String label;

  /// null — tugma nofaol (masalan, majburiy maydon bo'sh).
  final VoidCallback? onPressed;
  final FormSaveState state;

  /// Nom oldidagi belgi (null — belgisiz).
  final IconData? icon;

  /// ✓ ko'rsatilgach bir marta chaqiriladi.
  final VoidCallback? onDone;
  final Duration doneHold;

  /// Tugma ustidagi kichik kulrang izoh (masalan, nega nofaol).
  final String? caption;

  /// Tugma balandligi.
  static const height = 52.0;

  /// ✓ doirasiga aylanish davomiyligi.
  static const morph = Duration(milliseconds: 320);

  @override
  State<FormSaveBar> createState() => _FormSaveBarState();
}

class _FormSaveBarState extends State<FormSaveBar> with SingleTickerProviderStateMixin {
  late final AnimationController _done = AnimationController(vsync: this)..addStatusListener(_status);
  var _reported = false;
  var _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotionOf(context);
    if (widget.state == FormSaveState.done && _done.isDismissed && !_reported) _start();
  }

  @override
  void didUpdateWidget(FormSaveBar old) {
    super.didUpdateWidget(old);
    if (widget.state == old.state) return;
    if (widget.state == FormSaveState.done) {
      _start();
    } else {
      _done.value = 0;
      _reported = false;
    }
  }

  void _start() {
    _reported = false;
    _done.duration = (_reduce ? Duration.zero : FormSaveBar.morph) + widget.doneHold;
    _done.forward(from: 0);
  }

  void _status(AnimationStatus s) {
    if (s != AnimationStatus.completed || _reported || widget.state != FormSaveState.done) return;
    _reported = true;
    // Kadrdan keyin: chaqiruvchi sahifani yopishi mumkin (qurish paytida emas).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.state == FormSaveState.done) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _done.dispose();
    super.dispose();
  }

  /// ✓ ga aylanish ulushi (0..1).
  double get _morph {
    if (widget.state != FormSaveState.done) return 0;
    if (_reduce) return 1;
    final total = _done.duration?.inMicroseconds ?? 0;
    if (total <= 0) return 1;
    final end = FormSaveBar.morph.inMicroseconds / total;
    return Interval(0, end, curve: Curves.easeInOutCubic).transform(_done.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bottom = math.max(MediaQuery.viewInsetsOf(context).bottom, MediaQuery.paddingOf(context).bottom);
    final note = widget.caption;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7), width: 0.6)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (note != null && note.isNotEmpty) ...[
              Text(
                note,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
              ),
              const SizedBox(height: 8),
            ],
            LayoutBuilder(
              builder: (context, c) =>
                  AnimatedBuilder(animation: _done, builder: (context, _) => _button(context, c.maxWidth)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(BuildContext context, double full) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = widget.state;
    final busy = state == FormSaveState.busy;
    final done = state == FormSaveState.done;
    final enabled = widget.onPressed != null || busy || done;
    final m = _morph;
    final width = lerpDouble(full, FormSaveBar.height, m)!;
    final radius = lerpDouble(14, FormSaveBar.height / 2, m)!;
    final bg = enabled ? cs.primary : cs.onSurface.withValues(alpha: 0.12);
    final fg = enabled ? cs.onPrimary : cs.onSurface.withValues(alpha: 0.38);
    final fade = motionDurationOf(context, const Duration(milliseconds: 160));
    final tap = state == FormSaveState.idle ? widget.onPressed : null;
    final labelStyle =
        (theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
                theme.textTheme.labelLarge ??
                const TextStyle(fontSize: 16))
            .copyWith(color: fg);

    final Widget content;
    if (done) {
      // Nom yo'qoladi, ✓ "otilib" chiqadi (torayishning ikkinchi yarmida).
      final pop = _reduce ? 1.0 : Curves.easeOutBack.transform(((m - 0.45) / 0.55).clamp(0.0, 1.0));
      content = Transform.scale(
        scale: pop,
        child: Icon(AppIcons.check, size: 26, color: fg),
      );
    } else {
      content = Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            opacity: busy ? 0 : 1,
            duration: fade,
            child: _Label(label: widget.label, icon: widget.icon, style: labelStyle, color: fg),
          ),
          if (busy) SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg)),
        ],
      );
    }

    final shape = BorderRadius.circular(radius);
    return Semantics(
      button: true,
      enabled: tap != null,
      label: widget.label,
      excludeSemantics: true,
      onTap: tap,
      child: Center(
        child: SizedBox(
          width: width,
          child: PressScale(
            enabled: tap != null,
            child: Material(
              color: bg,
              borderRadius: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: tap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: FormSaveBar.height),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: done ? 0 : 20, vertical: done ? 0 : 12),
                    child: Center(widthFactor: 1, heightFactor: 1, child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nom va belgi: belgi bilan bir qatorga sig'masa — belgisiz; u ham
/// sig'masa — nom o'rtada bir necha qatorga o'raladi ("…" yo'q).
class _Label extends StatelessWidget {
  const _Label({required this.label, required this.icon, required this.style, required this.color});

  final String label;
  final IconData? icon;
  final TextStyle style;
  final Color color;

  static const _iconSize = 20.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final mark = icon;
      var withIcon = mark != null;
      if (withIcon && c.maxWidth.isFinite) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        withIcon = painter.width + _iconSize + _gap <= c.maxWidth;
        painter.dispose();
      }
      final text = Text(label, textAlign: TextAlign.center, style: style);
      if (!withIcon) return text;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(mark, size: _iconSize, color: color),
          const SizedBox(width: _gap),
          Flexible(child: text),
        ],
      );
    },
  );
}
