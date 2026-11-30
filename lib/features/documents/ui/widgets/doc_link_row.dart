import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Bosiladigan "kapsula" qator — `InfoCapsule` bilan bir ko'rinishda
/// (ingichka chegarali yumaloq qator, fonsiz bir rangli belgi, nomi va ostida
/// qisqa izoh), lekin ochilmaydi: o'ngdagi "›" — boshqa joyga o'tadi yoki
/// amalni bajaradi (2026-11-20, so'rov sahifasi). [busy] — "›" o'rnida
/// aylana. Hech narsa kesilmaydi; bosiladigan joy ≥ 48 pt.
class DocLinkRow extends StatelessWidget {
  const DocLinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.summary = '',
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String summary;

  /// null — nofaol.
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return Semantics(
      button: true,
      enabled: onTap != null && !busy,
      child: Material(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: cs.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  IconTile(icon: icon, size: 36, color: onTap == null ? cs.onSurfaceVariant : null),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
                        if (summary.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          FitText(
                            summary,
                            style: theme.textTheme.bodyMedium!.copyWith(
                              fontWeight: FontWeight.w500,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (busy)
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, strokeCap: StrokeCap.round),
                    )
                  else
                    Icon(AppIcons.chevronRight, size: 20, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
