/// Kalendar sahifasi bo'laklari (2026-11-24, egasi: "shablon dizaynlari
/// umuman bo'lmasin, yetim elementlarni to'g'irla" — `design/references/image
/// copy 55.png`): bo'lim sarlavhasi, kun guruhi yozuvi, bo'sh kun kartasi
/// (yolg'iz kulrang gap o'rniga), vosita kartasi ("Muddat kalkulyatori") va
/// bo'lim ichidagi xato.
library;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

/// Bo'lim sarlavhasi ("Bugun, 24-noyabr", "Yaqinlashayotgan"): oddiy yozuv,
/// to'q, 17 pt (kulrang KATTA HARF emas).
class CalendarSectionTitle extends StatelessWidget {
  const CalendarSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        header: true,
        child: FitText(
          text,
          minScale: 0.7,
          style: theme.textTheme.titleMedium!.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// "Yaqinlashayotgan" ichidagi kun yozuvi ("Ertaga, 25-noyabr").
class CalendarGroupLabel extends StatelessWidget {
  const CalendarGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        header: true,
        child: FitText(
          text,
          minScale: 0.7,
          style: theme.textTheme.labelLarge!.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Tanlangan kunda voqea yo'q: kalendar glifi, bitta gap va "Voqea qo'shish"
/// (shu kun bilan). [first] — kalendar butunlay bo'sh (yaqin kunlarda ham
/// voqea yo'q): "Hozircha voqea yo'q" va nima ko'rinishini aytadigan izoh.
class CalendarEmptyDay extends StatelessWidget {
  const CalendarEmptyDay({super.key, required this.onAdd, this.first = false});

  final VoidCallback onAdd;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        children: [
          const TintedGlyph(image: CalendarLabels.calendarGlyph, size: 44),
          const SizedBox(height: 12),
          FitText(
            first ? l.calendarEmptyTitle : l.calendarDayEmpty,
            textAlign: TextAlign.center,
            minScale: 0.7,
            style: theme.textTheme.titleSmall!.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (first) ...[
            const SizedBox(height: 4),
            FitText(
              l.calendarEmptyText,
              textAlign: TextAlign.center,
              minScale: 0.7,
              style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.4),
            ),
          ],
          const SizedBox(height: 16),
          InlineAction(
            key: const ValueKey('calendar-add-for-day'),
            label: l.calendarAdd,
            icon: AppIcons.add,
            chevron: false,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

class CalendarInlineError extends StatelessWidget {
  const CalendarInlineError({super.key, required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offline = error is ApiError && (error! as ApiError).isNetwork;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StateBar(
          icon: offline ? AppIcons.offline : AppIcons.warning,
          title: '',
          text: errorText(context, error),
          tone: offline ? StateBarTone.neutral : StateBarTone.danger,
        ),
        const SizedBox(height: 8),
        InlineAction(label: l.commonRetry, icon: AppIcons.refresh, chevron: false, onPressed: onRetry),
      ],
    );
  }
}
