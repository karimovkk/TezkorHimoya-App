import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';

/// Til yorlig'i (2026-11-18, foydalanuvchi talabi): yangi lotin alifbosi —
/// "yangi" (brend ko'kida), hozirgi lotin — "eski" (neytral). Kichik
/// kapsula; ekran o'quvchiga til nomi bilan birga o'qiladi.
class LanguageBadge extends StatelessWidget {
  const LanguageBadge({super.key, required this.label, this.accent = false});

  final String label;

  /// Brend ko'kida (yangi alifbo); aks holda neytral kulrang.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fg = accent ? cs.primary : cs.onSurfaceVariant;
    final bg = accent
        ? cs.primary.withValues(alpha: dark ? 0.22 : 0.1)
        : cs.onSurface.withValues(alpha: dark ? 0.1 : 0.06);
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 2, 7, 3),
        child: Text(
          label,
          maxLines: 1,
          style: theme.textTheme.labelSmall?.copyWith(
            color: fg,
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

/// Tilning o'z nomi va yorlig'i, ostida o'zbek yozuvi izohi (interfeys
/// tilida). Til tanlagichlarining umumiy matn qismi.
class LanguageLabel extends StatelessWidget {
  const LanguageLabel({super.key, required this.language, this.selected = false});

  final AppLanguage language;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final badge = language.badge(l);
    final hint = language.hint(l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              language.nativeName(l),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: selected ? cs.primary : cs.onSurface,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            if (badge != null) LanguageBadge(label: badge, accent: language == AppLanguage.uzLatn),
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ],
    );
  }
}

/// Pastdan chiqadigan til tanlash oynasi (ilova uslubidagi tanlash oynasi
/// kabi — [showActionSheet] qobig'i: ildiz navigatori, tutqich, xavfsiz
/// hudud): 5 til — o'zbekcha (eski / yangi alifbo, kirill), ruscha,
/// inglizcha. Tanlangani — och ko'k fon va "✓". Yopilsa — null.
Future<AppLanguage?> showLanguageSheet(BuildContext context, {required AppLanguage current}) =>
    showActionSheet<AppLanguage>(context, padBottom: false, builder: (_) => _LanguageSheet(current: current));

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet({required this.current});

  final AppLanguage current;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: SheetTitle(l.commonLanguage)),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              // 6 + qator ichidagi 14 = 20 pt: til nomi sarlavha bilan bir chiziqda.
              padding: EdgeInsets.fromLTRB(6, 0, 6, 12 + media.padding.bottom),
              children: [
                for (final lang in AppLanguage.values)
                  _LanguageSheetRow(
                    language: lang,
                    selected: lang == current,
                    onTap: () => Navigator.of(context).pop(lang),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageSheetRow extends StatelessWidget {
  const _LanguageSheetRow({required this.language, required this.selected, required this.onTap});

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const radius = BorderRadius.all(Radius.circular(14));
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? cs.primary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: LanguageLabel(language: language, selected: selected),
                    ),
                    const SizedBox(width: 12),
                    AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: motionDurationOf(context, const Duration(milliseconds: 160)),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(AppIcons.check, size: 14, color: cs.onPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
