/// Kalendar formalari (voqea, muddat kalkulyatori) uchun forma to'plamiga
/// (`core/widgets/form_kit`) qo'shimcha qatorlar — o'sha ko'rinishda: chapda
/// fonsiz glif, kichik yorliq, qiymat; hech narsa "…" bilan kesilmaydi.
/// Sahifa sarlavhasi ham shu yerda.
library;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

/// Ish qatori: papka glifi, "Ish", ish nomi va ostida kulrang raqami
/// ([note]); bosilsa ishlar ro'yxati ([onTap]). [trailing] — "›" o'rnida
/// (masalan, "Qayta urinish"). [error] — ostida qizil.
class CalendarCaseRow extends StatelessWidget {
  const CalendarCaseRow({
    super.key,
    required this.label,
    required this.value,
    this.note = '',
    this.onTap,
    this.error,
    this.trailing,
  });

  final String label;
  final String value;
  final String note;
  final VoidCallback? onTap;
  final String? error;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final problem = error;
    final bad = problem != null && problem.isNotEmpty;
    final tap = onTap;
    final end = trailing ?? (tap != null ? Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant) : null);
    return Semantics(
      button: tap != null,
      label: [label, value, if (note.isNotEmpty) note, if (bad) problem].join(', '),
      excludeSemantics: trailing == null,
      onTap: tap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: tap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 12, 11),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const TintedGlyph(icon: AppIcons.folder, size: 24),
                      const SizedBox(width: FormRowLabel.glyphGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FormRowLabel(label, error: bad),
                            const SizedBox(height: 2),
                            FitText(value, style: FormRowLabel.valueStyle(theme) ?? const TextStyle()),
                            if (note.isNotEmpty)
                              FitText(
                                note,
                                style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                              ),
                          ],
                        ),
                      ),
                      if (end != null) ...[const SizedBox(width: 8), end],
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: FormRowLabel.textIndent),
                    child: FormRowError(problem),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Almashtirgich qatori: glif, nom ([label]), ostida izoh ([note]), o'ngda
/// `Switch`; butun qator bosiladi (≥ 56 pt).
class CalendarToggleRow extends StatelessWidget {
  const CalendarToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.note = '',
    this.icon,
    this.image,
  });

  final String label;
  final String note;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;
  final String? image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final change = onChanged;
    final glyph = icon != null || image != null;
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: change == null ? null : () => change(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 9, 10, 9),
              child: Row(
                children: [
                  if (glyph) ...[
                    TintedGlyph(icon: icon, image: image, size: 24),
                    const SizedBox(width: FormRowLabel.glyphGap),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FitText(label, style: FormRowLabel.valueStyle(theme) ?? const TextStyle()),
                        if (note.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          // Uzun so'z (320 pt, katta matn) bo'linmaydi — shrift kichrayadi.
                          FitText(
                            note,
                            minScale: 0.6,
                            style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppSwitch(value: value, onChanged: change),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sahifa sarlavhasi (`AppBar.title`) — "…" bilan kesilmaydi: kerak bo'lsa
/// ikki qatorga o'raladi, panelga sig'masa shrift kichrayadi.
class CalendarPageTitle extends StatelessWidget {
  const CalendarPageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
      child: DefaultTextStyle.merge(
        softWrap: true,
        overflow: TextOverflow.clip,
        child: FitText(text, minScale: 0.5, fitHeight: true, style: const TextStyle(height: 1.15)),
      ),
    ),
  );
}
