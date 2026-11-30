import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Profil tabidagi menyu qatori — `MenuTile` ning aynan ko'rinishi (fonsiz
/// bir rangli belgi, nom, ostida izoh, o'ngda "›"), faqat tor ekran va katta
/// matnda ham so'z bo'linmaydi: nom o'raladi, eng uzun so'z sig'masa shrift
/// biroz kichrayadi ([FitText]). [destructive] — qizil ("Chiqish").
class ProfileMenuTile extends StatelessWidget {
  const ProfileMenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.color,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  /// Belgi rangi (standart `primary`).
  final Color? color;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tone = destructive ? cs.error : color;
    final sub = subtitle ?? '';
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // 2026-11-28 (egasi namunasi): chiziqli to'q kulrang belgi (rangli glif emas).
              Icon(icon, size: 22, color: tone ?? cs.onSurface.withValues(alpha: 0.82)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      title,
                      minScale: 0.6,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w500,
                        color: destructive ? cs.error : cs.onSurface,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      FitText(
                        sub,
                        minScale: 0.6,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null && !destructive) ...[
                const SizedBox(width: 8),
                Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
