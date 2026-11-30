import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

/// Forma bo'limi: ustida oddiy yozuvli sarlavha ([title] — 16 pt w600, to'q;
/// kulrang KATTA HARF EMAS), kerak bo'lsa bir qator izoh ([caption]) va
/// o'ngda kichik amal ([trailing]); ostida oq yumaloq karta ichida qatorlar
/// ([FormFieldRow], [FormTextRow]) — orasida ichkaridan boshlanuvchi ingichka
/// chiziq ([dividerIndent] — glifdan keyingi matn chizig'i).
///
/// [framed] = false — karta yo'q: tarkib o'zi karta bo'lgan bo'limlar
/// (`FormChoiceCards`, `FormQuickChips`) uchun; bolalar orasida [gap].
/// [header] — sarlavha va karta orasida (masalan, `FormQuickChips`:
/// "Bugun / Ertaga"), [footer] — karta ostida (izoh, kichik amal).
///
/// ```dart
/// FormSection(title: l.calendarWhen, children: [
///   FormFieldRow(icon: AppIcons.calendar, label: l.calendarDate, value: date, onTap: pickDate),
///   FormFieldRow(icon: AppIcons.schedule, label: l.calendarStart, value: start, onTap: pickStart),
/// ])
/// ```
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.children,
    this.title,
    this.caption,
    this.trailing,
    this.framed = true,
    this.gap = 12,
    this.dividerIndent = defaultDividerIndent,
    this.header,
    this.footer,
  });

  final List<Widget> children;
  final String? title;
  final String? caption;
  final Widget? trailing;
  final bool framed;

  /// Kartasiz bo'limda bolalar orasidagi joy.
  final double gap;

  /// Chiziq qatorning chap chetidan shuncha ichkarida boshlanadi.
  final double dividerIndent;

  /// Sarlavha va karta orasida.
  final Widget? header;

  /// Karta ostida.
  final Widget? footer;

  /// Qator ichki joyi (16) + glif (24) + oraliq (14).
  static const defaultDividerIndent = 54.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final head = title;
    final note = caption;
    final Widget body;
    if (framed) {
      body = AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) Divider(height: 1, thickness: 0.6, indent: dividerIndent, color: cs.outlineVariant),
              child,
            ],
          ],
        ),
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[if (i > 0) SizedBox(height: gap), child],
        ],
      );
    }
    final top = header;
    final bottom = footer;
    final titled = head != null || note != null || trailing != null;
    if (!titled && top == null && bottom == null) return body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (titled) ...[_title(theme, head, note), const SizedBox(height: 10)],
        if (top != null) ...[top, const SizedBox(height: 10)],
        body,
        if (bottom != null) ...[const SizedBox(height: 10), bottom],
      ],
    );
  }

  Widget _title(ThemeData theme, String? head, String? note) {
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (head != null)
                  Semantics(
                    header: true,
                    // Uzun so'z (ruscha, katta matn) sig'masa — shrift kichrayadi, so'z o'rtasidan bo'linmaydi.
                    child: LineFitText(
                      head,
                      maxLines: 3,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                if (note != null) ...[
                  if (head != null) const SizedBox(height: 2),
                  Text(note, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
