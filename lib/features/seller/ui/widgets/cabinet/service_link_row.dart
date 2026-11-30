import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Kartadagi ikkinchi darajali havola-qator (2026-11-23, "Xizmatlarim"):
/// fonsiz — chapda kichik belgi, ko'k nom va "›"; butun qator bosiladi
/// (≥ 48 pt). Nom kesilmaydi (kerak bo'lsa qatorlarga o'raladi). Bir
/// kartada bir nechta och-ko'k tugma "chiroq" bo'lib turmasin.
class ServiceLinkRow extends StatelessWidget {
  const ServiceLinkRow({super.key, required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onPressed != null;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final fg = enabled ? blue : cs.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Icon(icon, size: 20, color: fg),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(color: fg, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(AppIcons.chevronRight, size: 18, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
