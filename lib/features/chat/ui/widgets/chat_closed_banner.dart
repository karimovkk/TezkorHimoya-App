import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Yozish maydoni o'rnida: chat yopilgan (backend `read_only`) yoki
/// yakunlangan (409, `completed`/`closed`, Tezkor advokat ishi tugagan,
/// buyurtma yopilgan). Tarix o'qiladi, yangi xabar, fayl va qo'ng'iroq yo'q.
/// Pastki xavfsiz hududni o'zi hisobga oladi.
class ChatClosedBanner extends StatelessWidget {
  const ChatClosedBanner({super.key, required this.readOnly, this.note, this.action});

  final bool readOnly;

  /// Qo'shimcha izoh (masalan, baholash oynasi haqida).
  final String? note;

  /// Amal (masalan, mijoz uchun "Ishni baholang").
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconTile(icon: readOnly ? AppIcons.lock : AppIcons.completed, size: 40, color: cs.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      readOnly ? l.chatReadOnly : l.chatFinished,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.35),
                    ),
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 10),
                Text(note!, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
              if (action != null) ...[const SizedBox(height: 12), action!],
            ],
          ),
        ),
      ),
    );
  }
}
