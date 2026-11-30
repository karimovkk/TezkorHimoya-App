import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Fayl qatori: chapda belgi (yoki [thumbnail] — rasm eskizi), nomi (o'raladi,
/// kesilmaydi) va ostida "PDF · 1.9 MB · 2 bet". Ingichka chegarali, burchagi
/// yumaloq; bosilmaydi (amal — ostidagi tugma).
class DocFileChip extends StatelessWidget {
  const DocFileChip({super.key, required this.name, this.meta = '', this.thumbnail, this.image = false});

  final String name;
  final String meta;
  final Widget? thumbnail;

  /// Rasm fayli (eskiz bo'lmasa — galereya belgisi).
  final bool image;

  /// Ekrandagi nom: "_" o'rnida bo'shliq (hujjat ko'ruvchisidagi kabi) — uzun
  /// nom ("Mehnat_shartnomasi_2026-11-20.pdf") so'zlar orasida o'raladi.
  /// Faylning o'z nomi (ulashish, yuklab olish) o'zgarmaydi.
  static String display(String name) => name.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainer : cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          thumbnail != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  child: SizedBox.square(dimension: 44, child: thumbnail),
                )
              : IconTile(icon: image ? AppIcons.gallery : AppIcons.document, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bo'linmaydigan uzun bo'lak ("2026-11-21.pdf") ham sig'adi — shrift biroz kichrayadi.
                FitText(
                  display(name),
                  style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
