import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

/// Voqea kartasi (tanlangan kun va "Yaqinlashayotgan"; 2026-11-24, egasi:
/// "shablon dizaynlari umuman bo'lmasin" — `design/references/image copy
/// 55.png`): oq karta, chapda vaqt ustuni (boshlanishi katta, tugashi
/// ostida), ko'k chiziq, o'ngda tur glifi va nomi, voqea nomi, manzil,
/// eslatma va ish. Bosilsa — voqea oynasi ([onTap]), o'ngda "⋮" (yuklanayotganda
/// — aylana). Tor ekran yoki katta matnda vaqt tepaga chiqadi (ustun
/// torayib qolmasin). Bekor qilingan — kulrang, ustidan chizilgan;
/// o'tkazilgan — kulrang chiziq. Hech narsa "…" bilan kesilmaydi.
class CalendarEventCard extends StatelessWidget {
  const CalendarEventCard({super.key, required this.event, this.caseTitle = '', this.busy = false, this.onTap});

  final CalendarEvent event;

  /// Bog'langan ish nomi ('' — ko'rsatilmaydi).
  final String caseTitle;

  /// `.ics` yuklanmoqda.
  final bool busy;
  final VoidCallback? onTap;

  /// Vaqt ustunidan keyin mazmunga kamida shuncha joy qolmasa — vaqt tepaga chiqadi.
  static const minDetailsWidth = 168.0;

  static double _width(String text, TextStyle style, TextScaler scaler, TextDirection direction) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final e = event;
    final off = CalendarRules.cancelled(e);
    final past = off || CalendarRules.finished(e);
    // Qorong'i temada ko'k matn ochroq (kontrast ≥ 4.5:1).
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final muted = cs.onSurfaceVariant;
    final status = CalendarLabels.status(l, e);
    final kind = [CalendarLabels.type(l, e.type), if (status.isNotEmpty) status].join(' · ');
    final title = e.title.isEmpty ? CalendarLabels.type(l, e.type) : e.title;
    final start = e.startsAt == null ? '' : formatTime(e.startsAt);
    final endAt = e.endsAt;
    final end = endAt != null && e.startsAt != null && endAt.isAfter(e.startsAt!) ? formatTime(endAt) : '';
    final timeStyle = TextStyle(
      fontFamily: AppText.display,
      fontSize: 16,
      height: 1.25,
      fontWeight: FontWeight.w700,
      color: past ? muted : cs.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final endStyle = theme.textTheme.bodySmall!.copyWith(
      color: muted,
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            TintedGlyph(image: CalendarLabels.typeGlyph(e.type), size: 18, color: past ? muted : null),
            const SizedBox(width: 6),
            Expanded(
              child: FitText(
                kind,
                minScale: 0.7,
                style: theme.textTheme.labelMedium!.copyWith(color: past ? muted : blue, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FitText(
          title,
          minScale: 0.7,
          style: theme.textTheme.titleSmall!.copyWith(
            fontSize: 16,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: off ? muted : cs.onSurface,
            decoration: off ? TextDecoration.lineThrough : null,
          ),
        ),
        if (e.location.isNotEmpty) _Meta(icon: AppIcons.place, text: e.location),
        if (CalendarRules.showsReminder(e))
          _Meta(icon: AppIcons.notifications, text: CalendarLabels.reminder(l, e.reminderMinutes)),
        if (caseTitle.isNotEmpty) _Meta(icon: AppIcons.folder, text: caseTitle),
      ],
    );
    final trailing = SizedBox(
      width: 32,
      height: 28,
      child: Center(
        child: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(AppIcons.moreVertical, size: 20, color: muted),
      ),
    );
    final accent = DecoratedBox(
      decoration: BoxDecoration(color: past ? cs.outlineVariant : blue, borderRadius: BorderRadius.circular(2)),
    );
    return AppCard(
      onTap: busy ? null : onTap,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, c) {
          const pad = 14.0;
          const gap = 12.0;
          const bar = 3.0;
          final timeWidth =
              _width('00:00', timeStyle, MediaQuery.textScalerOf(context), Directionality.of(context)) + 2;
          final rest = c.maxWidth - pad - timeWidth - gap - bar - gap - 32 - 6;
          if (start.isNotEmpty && rest >= minDetailsWidth) {
            return Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(pad, 14, 6, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: timeWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(start, maxLines: 1, style: timeStyle),
                            if (end.isNotEmpty) Text(end, maxLines: 1, style: endStyle),
                          ],
                        ),
                      ),
                      const SizedBox(width: gap + bar + gap),
                      Expanded(child: details),
                      trailing,
                    ],
                  ),
                ),
                Positioned(left: pad + timeWidth + gap, top: 16, bottom: 16, width: bar, child: accent),
              ],
            );
          }
          // Vaqt tepada: "10:00–11:30", ostida mazmun.
          return Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(pad + bar + gap, 14, 6, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (start.isNotEmpty) ...[
                            FitText(end.isEmpty ? start : '$start–$end', minScale: 0.7, style: timeStyle),
                            const SizedBox(height: 6),
                          ],
                          details,
                        ],
                      ),
                    ),
                    trailing,
                  ],
                ),
              ),
              Positioned(left: pad, top: 16, bottom: 16, width: bar, child: accent),
            ],
          );
        },
      ),
    );
  }
}

/// Kichik kulrang ma'lumot qatori (belgi va matn; matn o'raladi).
class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    // Belgi matn bilan birga kattalashadi (katta matnda kichkina ko'rinmasin).
    final size = MediaQuery.textScalerOf(context).scale(15).clamp(15.0, 24.0);
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: size, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 6),
          Expanded(child: FitText(text, minScale: 0.7, style: style)),
        ],
      ),
    );
  }
}
