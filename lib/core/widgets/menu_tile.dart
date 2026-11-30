import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Menyu qatori: rangli belgi, nom, ixtiyoriy izoh va o'ngda "›" (yoki
/// [trailing]). [destructive] — qizil (masalan, "Chiqish").
///
/// [line] (2026-11-28, egasi namunasi — Profil): belgi chiziqli va to'q kulrang (rangli glif emas), qator biroz
/// balandroq; [value] — o'ngda kulrang qiymat ("O'zbekcha"), "›" dan oldin.
class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color,
    this.destructive = false,
    this.line = false,
    this.value,
  });

  /// Chiziqli belgi (namunadagidek).
  final bool line;

  /// O'ngdagi kulrang qiymat.
  final String? value;

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Belgi rangi (standart `primary`).
  final Color? color;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tone = destructive ? cs.error : color;
    final v = value ?? '';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: line ? 14 : 12),
        child: Row(
          children: [
            if (line)
              Icon(icon, size: 22, color: destructive ? cs.error : (color ?? cs.onSurface.withValues(alpha: 0.82)))
            else
              IconTile(icon: icon, size: 38, color: tone),
            SizedBox(width: line ? 16 : 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: destructive ? cs.error : cs.onSurface,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
            if (v.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  v,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
            const SizedBox(width: 8),
            trailing ??
                (onTap == null || destructive
                    ? const SizedBox.shrink()
                    : Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Menyu qatorlari guruhi: bitta karta ichida, orasida ingichka chiziq.
class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.children, this.title, this.line = false});

  final List<Widget> children;
  final String? title;

  /// Chiziqli belgili qatorlar ([MenuTile.line]) — chiziq belgidan keyin boshlanadi.
  final bool line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title!.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, letterSpacing: 0.6),
            ),
          ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: line ? 54 : 68,
                    color: cs.outlineVariant.withValues(alpha: 0.6),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
