import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Mijoz savoli yangi buyurtma kartasida (v3 "A", 2026-11-21 — egasi
/// tasdiqlagan prototip): fonsiz kulrang matn, [maxLines] qatordan uzun
/// bo'lsa oxirgi qatori so'nadi ("…" yo'q) va ostida ko'k "Batafsil ⌄";
/// bosilsa (butun savol bosiladi — joy ≥ 48 pt) matn silliq to'liq ochiladi,
/// yozuv "Yig'ish" bo'ladi. Matn doim to'liq joylashadi (ekran o'quvchi ham
/// to'liq o'qiydi), yopiq holatda faqat ko'rinadigan qismi chegaralanadi.
/// Mijozning o'z so'zlari — o'girilmaydi. "Harakatni kamaytirish"da darhol.
class ClientQuestion extends StatefulWidget {
  const ClientQuestion(this.text, {super.key, this.maxLines = 2});

  final String text;
  final int maxLines;

  @override
  State<ClientQuestion> createState() => _ClientQuestionState();
}

class _ClientQuestionState extends State<ClientQuestion> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 280);

  late final AnimationController _c = AnimationController(vsync: this, duration: _duration);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  bool _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c.duration = motionDurationOf(context, _duration);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (_open) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Qorong'i temada ko'k yozuv ochroq (kontrast ≥ 4.5:1).
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final base = theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.38);
    return LayoutBuilder(
      builder: (context, c) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        // Eng uzun so'z sig'magudek bo'lsa (tor ekran, katta matn) — shrift biroz kichrayadi.
        final k = FitText.fit(
          widget.text,
          base,
          scaler: scaler,
          direction: direction,
          maxWidth: c.maxWidth,
          minScale: 0.75,
        ).scale;
        final style = FitText.scaled(base, k);
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          textDirection: direction,
          textScaler: scaler,
        )..layout(maxWidth: c.maxWidth);
        final full = painter.height;
        painter
          ..maxLines = widget.maxLines
          ..layout(maxWidth: c.maxWidth);
        final over = painter.didExceedMaxLines;
        final shut = painter.height;
        painter.dispose();
        final text = Text(widget.text, style: style);
        if (!over) return text;
        final body = AnimatedBuilder(
          animation: _t,
          builder: (context, child) {
            final t = _t.value;
            final fade = 1 - t;
            final clipped = ClipRect(
              child: Align(
                alignment: AlignmentDirectional.topStart,
                heightFactor: (lerpDouble(shut, full, t)! / full).clamp(0.0, 1.0),
                child: child,
              ),
            );
            if (fade <= 0) return clipped;
            // Oxirgi ko'rinadigan qator so'nadi (pastga qarab shaffoflashadi).
            return ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black,
                  Colors.black,
                  Colors.black.withValues(alpha: 1 - 0.82 * fade),
                ],
                stops: const [0, 0.55, 1],
              ).createShader(r),
              child: clipped,
            );
          },
          child: text,
        );
        return Semantics(
          container: true,
          button: true,
          expanded: _open,
          onTapHint: _open ? l.coreKitReadLess : l.coreKitReadMore,
          child: InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                body,
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 36),
                  child: Row(
                    children: [
                      Flexible(
                        child: ExcludeSemantics(
                          child: Text(
                            _open ? l.coreKitReadLess : l.coreKitReadMore,
                            style: theme.textTheme.labelLarge?.copyWith(color: blue, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      RotationTransition(
                        turns: Tween<double>(begin: 0, end: 0.5).animate(_t),
                        child: Icon(AppIcons.expand, size: 16, color: blue),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
