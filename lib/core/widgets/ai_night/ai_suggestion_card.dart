import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Tayyor savol kartasi (AI sahifasi, 2026-11-17): tepada fonsiz belgi va
/// "↗", ostida savol. Bosilsa savol darhol yuboriladi ([onTap] null — xira
/// sahifada bosilmaydi).
///
/// Mijoz sahifasida savol 3 qatorgacha ([maxLines]). [fitWidth] berilsa
/// (karta eni, pt) — qatorlar cheklanmaydi va hech narsa kesilmaydi: eng uzun
/// so'z sig'masa shrift biroz kichrayadi (so'z o'rtasidan bo'linmaydi; TH AI).
class AiSuggestionCard extends StatelessWidget {
  const AiSuggestionCard({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
    this.maxLines = 3,
    this.fitWidth,
  });

  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final int? maxLines;
  final double? fitWidth;

  static const padding = EdgeInsets.fromLTRB(14, 14, 12, 14);

  /// So'z sig'ishi uchun shrift shundan ko'p kichraymaydi.
  static const minScale = 0.6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.35);
    final width = fitWidth;
    final Widget label;
    if (width == null) {
      label = Text(text, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style);
    } else {
      final effective = DefaultTextStyle.of(context).style.merge(style);
      final k = FitText.fit(
        text,
        effective,
        scaler: MediaQuery.textScalerOf(context),
        direction: Directionality.of(context),
        maxWidth: width - padding.horizontal,
        minScale: minScale,
      ).scale;
      label = Text(text, style: FitText.scaled(effective, k));
    }
    return AppCard(
      onTap: onTap,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(icon: icon, size: 36),
              const Spacer(),
              Icon(AppIcons.arrowUpRight, size: 16, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 12),
          label,
        ],
      ),
    );
  }
}

/// Tayyor savollar gorizontal qatorda: ekran chetigacha boradi, ichida 16 dan
/// boshlanadi; kartalar balandligi teng (eng ko'p matnlisiga). [onAsk] null —
/// savol berib bo'lmaydi.
class AiSuggestionRow extends StatelessWidget {
  const AiSuggestionRow({
    super.key,
    required this.items,
    required this.onAsk,
    this.cardWidth = 196,
    this.maxLines = 3,
    this.fitWords = false,
  });

  /// Belgi va savol.
  final List<(IconData, String)> items;
  final ValueChanged<String>? onAsk;
  final double cardWidth;
  final int? maxLines;

  /// Hech narsa kesilmasin ([AiSuggestionCard.fitWidth]).
  final bool fitWords;

  @override
  Widget build(BuildContext context) {
    final ask = onAsk;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              SizedBox(
                width: cardWidth,
                child: AiSuggestionCard(
                  icon: items[i].$1,
                  text: items[i].$2,
                  onTap: ask == null ? null : () => ask(items[i].$2),
                  maxLines: maxLines,
                  fitWidth: fitWords ? cardWidth : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
