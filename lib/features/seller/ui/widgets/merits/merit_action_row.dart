import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Forma kartasidagi amal qatori ("Fayl qo'shish", "Yana lavozim qo'shish"):
/// chapda fonsiz glif, ko'k qalin nom, ostida kulrang izoh ([caption]),
/// o'ngda "+". Butun qator bosiladi (≥ 56 pt); nom "…" bilan kesilmaydi.
class MeritActionRow extends StatelessWidget {
  const MeritActionRow({super.key, required this.label, required this.onTap, this.image, this.caption = ''});

  final String label;
  final String caption;
  final String? image;

  /// null — nofaol (so'rov ketmoqda).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onTap != null;
    final blue = !enabled
        ? cs.onSurfaceVariant
        : dark
        ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)!
        : cs.primary;
    return Semantics(
      button: true,
      enabled: enabled,
      label: [label, if (caption.isNotEmpty) caption].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 12, 11),
              child: Row(
                children: [
                  TintedGlyph(image: image, icon: image == null ? AppIcons.add : null, size: 24, color: blue),
                  const SizedBox(width: FormRowLabel.glyphGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FitText(
                          label,
                          style: theme.textTheme.titleSmall!.copyWith(color: blue, fontWeight: FontWeight.w700),
                        ),
                        if (caption.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          FitText(
                            caption,
                            style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(AppIcons.add, size: 20, color: blue),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
