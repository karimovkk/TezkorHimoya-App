import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/choice_pill.dart';

/// AI qidiruv kartasi: qidirmoqda / N ta topdi (+ xulosa) / topmadi,
/// ogohlantirish va AI taklif qilgan xizmatlar (bosilsa — xizmat filtri).
/// Hech narsa bo'lmasa chizilmaydi.
class AiSearchStatus extends StatelessWidget {
  const AiSearchStatus({
    super.key,
    required this.thinking,
    required this.result,
    required this.shownCount,
    required this.selectedService,
    required this.onService,
  });

  final bool thinking;

  /// Joriy so'rov uchun natija (bo'sh bo'lishi mumkin).
  final MarketAiResult? result;

  /// Filtrlangan ro'yxat uzunligi.
  final int shownCount;
  final String selectedService;
  final ValueChanged<String> onService;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final r = result;
    if (!thinking && r == null) return const SizedBox.shrink();
    final hit = r != null && r.matches.isNotEmpty;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final suggested = r?.suggestedServices.where((x) => x.title.isNotEmpty).take(5).toList() ?? const [];

    return AppCard(
      color: tintOf(theme, cs.primary, theme.brightness == Brightness.dark ? 0.10 : 0.045),
      padding: const EdgeInsets.all(14),
      child: MotionSize(
        duration: const Duration(milliseconds: 220),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const IconTile(icon: AppIcons.aiFill, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    thinking ? l.lawyersAiThinking : (hit ? l.lawyersAiFound(shownCount) : l.lawyersAiNone),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (thinking) ...[
                  const SizedBox(width: 10),
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2, strokeCap: StrokeCap.round),
                  ),
                ],
              ],
            ),
            if (!thinking && r != null) ...[
              if (hit && r.summary.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(serverText(context, r.summary), style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(AppIcons.info, size: 15, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.disclaimer.isNotEmpty && lang == 'uz'
                          ? serverText(context, r.disclaimer)
                          : l.lawyersAiDisclaimer,
                      style: muted,
                    ),
                  ),
                ],
              ),
              if (suggested.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(l.lawyersAiSuggested, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in suggested)
                      ChoicePill(
                        dense: true,
                        raised: true,
                        label: serverText(context, s.title),
                        selected: selectedService == s.id,
                        onTap: () => onService(selectedService == s.id ? '' : s.id),
                      ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
