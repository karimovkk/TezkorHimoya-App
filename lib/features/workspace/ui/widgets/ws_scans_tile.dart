import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_item_tile.dart';

/// "Fayllar"ning eng yuqori darajasidagi "Skanerlangan hujjatlar" papkasi (2026-11-23, egasi: "skanerlangan
/// hujjat fayllar bo'limida ham bo'lishi kerak"): telefondagi skanerlar soni; bosilsa — "Skanerlarim" (ko'rish,
/// ulashish, nomini o'zgartirish, yangi skan). Oddiy papka kartasi ([WsItemTile]) kabi, "⋮" o'rnida "›".
class WsScansTile extends StatelessWidget {
  const WsScansTile({super.key, required this.count, required this.onOpen});

  /// Skanerlar soni (null — hali o'qilmoqda).
  final int? count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;
    final muted = text.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final n = count;
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Semantics(
        button: true,
        child: Row(
          children: [
            SizedBox.square(
              dimension: WsItemTile.glyphSize,
              child: Image.asset(
                'assets/images/glyphs/scanner.png',
                color: cs.primary,
                colorBlendMode: BlendMode.srcIn,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Katta matnda uzun so'z ham sig'adi (shrift biroz kichrayadi, so'z bo'linmaydi).
                  FitText(l.workspaceScansFolder, style: text.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  FitText(n == null ? ' ' : (n == 0 ? l.workspaceScansEmpty : l.workspaceScansCount(n)), style: muted),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ExcludeSemantics(child: Icon(AppIcons.chevronRight, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
