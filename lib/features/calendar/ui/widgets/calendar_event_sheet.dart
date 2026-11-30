import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

/// Voqea oynasidagi amal.
enum CalendarEventAction { ics, edit, openCase, delete }

/// Voqea oynasi (karta bosilganda; 2026-11-24, egasi: "modalkalar juda oddiy,
/// tushunarsiz" — `design/references/image copy 56.png`): tepada tur glifi,
/// tur nomi va voqea nomi, ostida qachon, qayerda va qaysi ish; keyin
/// amallar — "Telefon kalendariga qo'shish", "Tahrirlash", "Ishni ochish"
/// (ish bog'langan va "Mening ishlarim" ochiq bo'lsa) va qizil "O'chirish".
/// Tanlangan amal qaytariladi ([CalendarEventAction]); oyna yopilsa — null.
class CalendarEventSheet extends StatelessWidget {
  const CalendarEventSheet({
    super.key,
    required this.event,
    required this.today,
    this.caseTitle = '',
    this.canOpenCase = false,
  });

  final CalendarEvent event;
  final DateTime today;
  final String caseTitle;
  final bool canOpenCase;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final lang = CalendarLabels.langOf(context);
    final e = event;
    final past = CalendarRules.cancelled(e) || CalendarRules.finished(e);
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final status = CalendarLabels.status(l, e);
    final kind = [CalendarLabels.type(l, e.type), if (status.isNotEmpty) status].join(' · ');
    final title = e.title.isEmpty ? CalendarLabels.type(l, e.type) : e.title;
    final when = CalendarLabels.when(l, e, lang, today: today);
    void pick(CalendarEventAction a) => Navigator.of(context).pop(a);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TintedGlyph(
                  image: CalendarLabels.typeGlyph(e.type),
                  size: 44,
                  color: past ? cs.onSurfaceVariant : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        kind,
                        minScale: 0.7,
                        style: theme.textTheme.labelLarge!.copyWith(
                          color: past ? cs.onSurfaceVariant : blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Semantics(header: true, child: FitText(title, minScale: 0.6, style: SheetTitle.styleOf(theme))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (when.isNotEmpty) _Info(icon: AppIcons.schedule, text: when),
          if (e.location.isNotEmpty) _Info(icon: AppIcons.place, text: e.location),
          if (CalendarRules.showsReminder(e))
            _Info(icon: AppIcons.notifications, text: CalendarLabels.reminder(l, e.reminderMinutes)),
          if (caseTitle.isNotEmpty) _Info(icon: AppIcons.folder, text: caseTitle),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 0.6, indent: 20, endIndent: 20, color: cs.outlineVariant),
          const SizedBox(height: 6),
          _Action(
            key: const ValueKey('calendar-action-ics'),
            image: CalendarLabels.calendarGlyph,
            label: l.calendarActionIcs,
            onTap: () => pick(CalendarEventAction.ics),
          ),
          _Action(
            key: const ValueKey('calendar-action-edit'),
            icon: AppIcons.edit,
            label: l.calendarActionEdit,
            onTap: () => pick(CalendarEventAction.edit),
          ),
          if (canOpenCase && e.caseId.isNotEmpty)
            _Action(
              key: const ValueKey('calendar-action-case'),
              icon: AppIcons.folder,
              label: l.calendarActionCase,
              onTap: () => pick(CalendarEventAction.openCase),
            ),
          _Action(
            key: const ValueKey('calendar-action-delete'),
            icon: AppIcons.delete,
            label: l.calendarActionDelete,
            danger: true,
            onTap: () => pick(CalendarEventAction.delete),
          ),
        ],
      ),
    );
  }
}

/// Ma'lumot qatori: kulrang belgi va matn (o'raladi).
class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final size = MediaQuery.textScalerOf(context).scale(18).clamp(18.0, 28.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: size, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: FitText(
              text,
              minScale: 0.7,
              style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurface, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Amal qatori: fonsiz glif va nom (≥ 56 pt); xavfli amal — qizil.
class _Action extends StatelessWidget {
  const _Action({super.key, required this.label, required this.onTap, this.icon, this.image, this.danger = false});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final String? image;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = danger ? cs.error : null;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Row(
              children: [
                TintedGlyph(icon: icon, image: image, size: 24, color: color),
                const SizedBox(width: 14),
                Expanded(
                  child: FitText(
                    label,
                    minScale: 0.7,
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                      color: danger ? cs.error : cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
