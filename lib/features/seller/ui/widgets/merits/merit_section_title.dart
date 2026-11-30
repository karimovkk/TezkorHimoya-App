import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Forma bo'limining sarlavhasi (`FormSection(header: …)` uchun; ko'rinishi
/// `FormSection.title` bilan bir xil — 16 pt w600, ostida kulrang izoh,
/// o'ngda kichik belgi yoki amal): sarlavha va izoh [FitText] bilan —
/// ruscha uzun so'z ("Документ-основание") tor ekran va katta matnda ham
/// bo'linmaydi, shrift kichrayadi. Ekran o'quvchida — sarlavha.
class MeritSectionTitle extends StatelessWidget {
  const MeritSectionTitle({super.key, required this.title, this.caption, this.trailing});

  final String title;
  final String? caption;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final note = caption;
    final end = trailing;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: FitText(
                    title,
                    style: theme.textTheme.titleMedium!.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                if (note != null && note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  FitText(note, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
                ],
              ],
            ),
          ),
          if (end != null) ...[const SizedBox(width: 8), end],
        ],
      ),
    );
  }
}
