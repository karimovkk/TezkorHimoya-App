/// Vazifa formasi va tafsilotining kichik qismlari (asosiy ko'rinish —
/// `core/widgets/form_kit`): karta ichidagi amal qatori, ramkasiz maydon
/// bezagi va sahifa sarlavhasi. Hech narsa "…" bilan kesilmaydi.
library;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Karta ichidagi amal qatori ([FormSection] ichida, `FormFieldRow` bilan
/// bir o'lchamda): chapda fonsiz glif ([image] yoki [icon]), ko'k qalin nom,
/// o'ngda "›" ([chevron]) yoki kutish aylanasi ([busy]). Butun qator
/// bosiladi (≥ 56 pt); [onTap] null — nofaol (kulrang).
class TaskActionRow extends StatelessWidget {
  const TaskActionRow({
    super.key,
    required this.label,
    this.icon,
    this.image,
    this.onTap,
    this.chevron = false,
    this.busy = false,
  }) : assert(icon != null || image != null, 'TaskActionRow: icon yoki image kerak');

  final String label;
  final IconData? icon;
  final String? image;
  final VoidCallback? onTap;
  final bool chevron;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final enabled = onTap != null && !busy;
    final fg = enabled || busy ? blue : cs.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
              child: Row(
                children: [
                  TintedGlyph(icon: icon, image: image, size: 24, color: fg),
                  const SizedBox(width: FormRowLabel.glyphGap),
                  Expanded(
                    child: FitText(
                      label,
                      minScale: 0.6,
                      style: theme.textTheme.titleSmall!.copyWith(color: fg, fontWeight: FontWeight.w600, height: 1.3),
                    ),
                  ),
                  if (busy)
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, strokeCap: StrokeCap.round),
                    )
                  else if (chevron)
                    Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ramkasiz maydon bezagi (karta ichidagi qatorlar uchun).
InputDecoration taskBareDecoration({String? hint}) => InputDecoration(
  isDense: true,
  filled: false,
  contentPadding: EdgeInsets.zero,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  hintText: hint,
  // Namuna matni ham "…" bilan kesilmaydi (tor ekran, katta matn).
  hintMaxLines: 8,
  counterText: '',
);

/// Sahifa sarlavhasi (`AppBar.title`) — "…" bilan kesilmaydi: kerak bo'lsa
/// ikki qatorga o'raladi, panelga sig'masa shrift kichrayadi.
class TaskPageTitle extends StatelessWidget {
  const TaskPageTitle(this.text, {super.key});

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
