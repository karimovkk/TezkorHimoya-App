import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

/// Sozlama qatori: fonsiz belgi, nom (eng uzun so'z kalit yoniga sig'masa —
/// shrift kichrayadi, so'z bo'linmaydi va "…" yo'q), ixtiyoriy izoh va
/// o'ngda kalit. Butun qator bosiladi (≥ 48 pt).
class NotificationPrefTile extends StatelessWidget {
  const NotificationPrefTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onToggle,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sub = subtitle;
    return Semantics(
      toggled: value,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                IconTile(icon: icon, size: 38, color: iconColor),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        title,
                        style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w500, color: cs.onSurface),
                      ),
                      if (sub != null && sub.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        FitText(
                          sub,
                          style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ExcludeSemantics(
                  child: AppSwitch(value: value, shrinkWrap: true, onChanged: (_) => onToggle()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
