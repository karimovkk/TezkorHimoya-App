import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Iqtibos bloki (2026-11-20; mijoz savoli — advokatning qaror kartasi va
/// buyurtma sahifasi): och fon, ixtiyoriy yorliq ([label]: "Mijoz savoli")
/// va matn.
///
/// Matn [maxLines] qatordan uzun bo'lsa — oxirgi qator so'nadi va ostida
/// "Batafsil"; bosilsa (butun blok bosiladi — joy ≥ 48 pt) matn silliq
/// to'liq ochiladi, yozuv "Yig'ish" ga o'zgaradi. "…" bilan kesilmaydi: matn
/// doim to'liq joylashadi (ekran o'quvchi ham to'liq o'qiydi), yopiq holatda
/// faqat ko'rinadigan qismi chegaralanadi. "Harakatni kamaytirish"da darhol.
class QuoteBlock extends StatefulWidget {
  const QuoteBlock(this.text, {super.key, this.label = '', this.maxLines = 4, this.initiallyOpen = false});

  final String text;
  final String label;
  final int maxLines;
  final bool initiallyOpen;

  @override
  State<QuoteBlock> createState() => _QuoteBlockState();
}

class _QuoteBlockState extends State<QuoteBlock> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 280);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _duration,
    value: widget.initiallyOpen ? 1 : 0,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late bool _open = widget.initiallyOpen;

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
    final base = theme.textTheme.bodyMedium!.copyWith(height: 1.38, color: cs.onSurface);
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final radius = BorderRadius.circular(14);
    final label = widget.label.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(widget.label, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
          );
    return LayoutBuilder(
      builder: (context, c) {
        const pad = EdgeInsets.fromLTRB(12, 10, 12, 10);
        final width = c.maxWidth - pad.horizontal;
        // Eng uzun so'z sig'magudek bo'lsa (tor ekran, katta matn) — shrift biroz kichrayadi.
        final k = FitText.fit(
          widget.text,
          base,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          maxWidth: width,
          minScale: 0.75,
        ).scale;
        final style = FitText.scaled(base, k);
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: width);
        final full = painter.height;
        painter
          ..maxLines = widget.maxLines
          ..layout(maxWidth: width);
        final over = painter.didExceedMaxLines;
        final shut = painter.height;
        painter.dispose();
        final text = Text(widget.text, style: style);
        if (!over) {
          return Container(
            width: double.infinity,
            padding: pad,
            decoration: BoxDecoration(
              color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
              borderRadius: radius,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [?label, text]),
          );
        }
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
                stops: const [0, 0.62, 1],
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
          child: Material(
            color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _toggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ?label,
                    body,
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 34),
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
            ),
          ),
        );
      },
    );
  }
}
