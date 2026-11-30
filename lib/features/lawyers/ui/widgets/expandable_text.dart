import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

/// Uzun matn: [maxLines] qatorgacha ko'rsatiladi, sig'masa "Batafsil o'qish"
/// bilan silliq ochiladi va "Yig'ish" bilan yopiladi.
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.maxLines = 5, this.style});

  final String text;
  final int maxLines;
  final TextStyle? style;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = DefaultTextStyle.of(context).style
        .merge(widget.style ?? theme.textTheme.bodyMedium?.copyWith(height: 1.5));
    return LayoutBuilder(
      builder: (context, c) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: c.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MotionSize(
              duration: const Duration(milliseconds: 260),
              child: Text(
                widget.text,
                style: style,
                maxLines: _open ? null : widget.maxLines,
                overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis,
              ),
            ),
            if (long)
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                  // Bosish joyi ≥ 48 pt (2026-11-28 tekshiruvi: 36 edi).
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => setState(() => _open = !_open),
                child: Text(_open ? l.lawyersReadLess : l.lawyersReadMore),
              ),
          ],
        );
      },
    );
  }
}
